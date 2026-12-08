import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ChatEncryptionService {
  ChatEncryptionService._();

  static final ChatEncryptionService instance = ChatEncryptionService._();

  static const String _keyringPrefix = 'maskify_chat_keyring_';
  static const String _backupVersion = 'v2';

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  final X25519 _keyExchange = X25519();
  final Pbkdf2 _pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 150000,
    bits: 256,
  );
  final Hkdf _hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);
  final AesGcm _aes = AesGcm.with256bits();
  final Random _random = Random.secure();
  final Map<String, _StoredKeyRing> _keyringCache = <String, _StoredKeyRing>{};
  final Map<String, Future<SimpleKeyPair>> _keyPairCache = <String, Future<SimpleKeyPair>>{};

  Future<String> ensureAndGetPublicKey(String userId) async {
    final keyring = await _getOrCreateKeyring(userId);
    return keyring.current.publicKeyB64;
  }

  Future<String> getCurrentKeyId(String userId) async {
    final keyring = await _getOrCreateKeyring(userId);
    return keyring.currentKeyId;
  }

  Future<Map<String, dynamic>> rotateKeyAndCreateEncryptedBackup({
    required String userId,
    required String recoveryPassphrase,
  }) async {
    final keyring = await _getOrCreateKeyring(userId);
    final rotatedKey = await _generateKeyRecord();

    final updated = _StoredKeyRing(
      currentKeyId: rotatedKey.keyId,
      keys: [
        ...keyring.keys.where((item) => item.keyId != rotatedKey.keyId),
        rotatedKey,
      ],
    );

    await _saveKeyring(userId, updated);
    return createEncryptedBackup(userId: userId, recoveryPassphrase: recoveryPassphrase);
  }

  Future<Map<String, dynamic>> createEncryptedBackup({
    required String userId,
    required String recoveryPassphrase,
  }) async {
    final keyring = await _getOrCreateKeyring(userId);
    final keyringJson = jsonEncode(keyring.toJson());

    final salt = _randomBytes(16);
    final key = await _pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(recoveryPassphrase)),
      nonce: salt,
    );

    final nonce = _randomBytes(12);
    final box = await _aes.encrypt(
      utf8.encode(keyringJson),
      secretKey: key,
      nonce: nonce,
      aad: utf8.encode('maskify-chat-backup-$_backupVersion'),
    );

    return {
      'version': _backupVersion,
      'createdAtMs': DateTime.now().millisecondsSinceEpoch,
      'currentKeyId': keyring.currentKeyId,
      'cipherText': base64Encode(box.cipherText),
      'nonce': base64Encode(box.nonce),
      'mac': base64Encode(box.mac.bytes),
      'salt': base64Encode(salt),
    };
  }

  Future<void> recoverFromEncryptedBackup({
    required String userId,
    required String recoveryPassphrase,
    required Map<String, dynamic> backup,
  }) async {
    final cipherTextB64 = backup['cipherText'] as String? ?? '';
    final nonceB64 = backup['nonce'] as String? ?? '';
    final macB64 = backup['mac'] as String? ?? '';
    final saltB64 = backup['salt'] as String? ?? '';

    if (cipherTextB64.isEmpty || nonceB64.isEmpty || macB64.isEmpty || saltB64.isEmpty) {
      throw Exception('Invalid recovery backup payload.');
    }

    final key = await _pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(recoveryPassphrase)),
      nonce: base64Decode(saltB64),
    );

    final clear = await _aes.decrypt(
      SecretBox(
        base64Decode(cipherTextB64),
        nonce: base64Decode(nonceB64),
        mac: Mac(base64Decode(macB64)),
      ),
      secretKey: key,
      aad: utf8.encode('maskify-chat-backup-$_backupVersion'),
    );

    final decoded = jsonDecode(utf8.decode(clear)) as Map<String, dynamic>;
    final restored = _StoredKeyRing.fromJson(decoded);
    await _saveKeyring(userId, restored);
  }

  Future<Map<String, String>> encryptForDirectMessage({
    required String chatId,
    required String senderUserId,
    required String recipientUserId,
    required String recipientPublicKeyBase64,
    required String recipientKeyId,
    required String plaintext,
  }) async {
    final keyring = await _getOrCreateKeyring(senderUserId);
    final senderRecord = keyring.current;
    final senderPair = await _toKeyPairCached(senderRecord);
    final recipientPublicKey = SimplePublicKey(
      base64Decode(recipientPublicKeyBase64),
      type: KeyPairType.x25519,
    );

    final secretKey = await _deriveSharedSecret(
      myKeyPair: senderPair,
      remotePublicKey: recipientPublicKey,
      chatId: chatId,
    );

    final nonce = _randomBytes(12);
    final secretBox = await _aes.encrypt(
      utf8.encode(plaintext),
      secretKey: secretKey,
      nonce: nonce,
      aad: utf8.encode(chatId),
    );

    return {
      'cipherText': base64Encode(secretBox.cipherText),
      'nonce': base64Encode(secretBox.nonce),
      'mac': base64Encode(secretBox.mac.bytes),
      'senderPublicKey': senderRecord.publicKeyB64,
      'senderKeyId': senderRecord.keyId,
      'recipientPublicKey': recipientPublicKeyBase64,
      'recipientKeyId': recipientKeyId,
      'senderId': senderUserId,
      'recipientId': recipientUserId,
    };
  }

  Future<String> decryptDirectMessage({
    required String chatId,
    required String currentUserId,
    required String remotePublicKeyBase64,
    required String cipherTextBase64,
    required String nonceBase64,
    required String macBase64,
    String? localPreferredKeyId,
  }) async {
    final keyring = await _getOrCreateKeyring(currentUserId);
    final remotePublicKey = SimplePublicKey(
      base64Decode(remotePublicKeyBase64),
      type: KeyPairType.x25519,
    );

    final secretBox = SecretBox(
      base64Decode(cipherTextBase64),
      nonce: base64Decode(nonceBase64),
      mac: Mac(base64Decode(macBase64)),
    );

    final candidates = <_StoredKeyRecord>[];
    if (localPreferredKeyId != null) {
      final preferred = keyring.findById(localPreferredKeyId);
      if (preferred != null) {
        candidates.add(preferred);
      }
    }
    candidates.addAll(
      keyring.keys.where(
        (record) => localPreferredKeyId == null || record.keyId != localPreferredKeyId,
      ),
    );

    for (final local in candidates) {
      try {
        final secretKey = await _deriveSharedSecret(
          myKeyPair: await _toKeyPairCached(local),
          remotePublicKey: remotePublicKey,
          chatId: chatId,
        );

        final clearBytes = await _aes.decrypt(
          secretBox,
          secretKey: secretKey,
          aad: utf8.encode(chatId),
        );

        return utf8.decode(clearBytes);
      } catch (_) {
        // Try next key from keyring.
      }
    }

    throw Exception('Message decryption failed with local keyring.');
  }

  Future<SecretKey> _deriveSharedSecret({
    required SimpleKeyPair myKeyPair,
    required SimplePublicKey remotePublicKey,
    required String chatId,
  }) async {
    final sharedSecret = await _keyExchange.sharedSecretKey(
      keyPair: myKeyPair,
      remotePublicKey: remotePublicKey,
    );

    return _hkdf.deriveKey(
      secretKey: sharedSecret,
      nonce: utf8.encode('maskify-chat-salt-v1'),
      info: utf8.encode('maskify-chat/$chatId'),
    );
  }

  Future<_StoredKeyRing> _getOrCreateKeyring(String userId) async {
    final storageKey = '$_keyringPrefix$userId';
    final cached = _keyringCache[storageKey];
    if (cached != null) {
      return cached;
    }

    final raw = await _secureStorage.read(key: storageKey);

    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final keyring = _StoredKeyRing.fromJson(decoded);
      _keyringCache[storageKey] = keyring;
      return keyring;
    }

    final first = await _generateKeyRecord();
    final created = _StoredKeyRing(currentKeyId: first.keyId, keys: [first]);
    await _saveKeyring(userId, created);
    return created;
  }

  Future<void> _saveKeyring(String userId, _StoredKeyRing keyring) async {
    final storageKey = '$_keyringPrefix$userId';
    await _secureStorage.write(key: storageKey, value: jsonEncode(keyring.toJson()));
    _keyringCache[storageKey] = keyring;
  }

  Future<SimpleKeyPair> _toKeyPairCached(_StoredKeyRecord record) {
    return _keyPairCache.putIfAbsent(
      record.privateSeedB64,
      () => _keyExchange.newKeyPairFromSeed(base64Decode(record.privateSeedB64)),
    );
  }

  Future<_StoredKeyRecord> _generateKeyRecord() async {
    final pair = await _keyExchange.newKeyPair();
    final privateBytes = await pair.extractPrivateKeyBytes();
    final publicKey = await pair.extractPublicKey();

    return _StoredKeyRecord(
      keyId: '${DateTime.now().millisecondsSinceEpoch}_${_random.nextInt(1 << 31)}',
      privateSeedB64: base64Encode(privateBytes),
      publicKeyB64: base64Encode(publicKey.bytes),
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
    );
  }

  Uint8List _randomBytes(int length) {
    final bytes = List<int>.generate(length, (_) => _random.nextInt(256));
    return Uint8List.fromList(bytes);
  }
}

class _StoredKeyRing {
  const _StoredKeyRing({
    required this.currentKeyId,
    required this.keys,
  });

  final String currentKeyId;
  final List<_StoredKeyRecord> keys;

  _StoredKeyRecord get current {
    return keys.firstWhere(
      (item) => item.keyId == currentKeyId,
      orElse: () => keys.first,
    );
  }

  _StoredKeyRecord? findById(String keyId) {
    for (final key in keys) {
      if (key.keyId == keyId) {
        return key;
      }
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
        'currentKeyId': currentKeyId,
        'keys': keys.map((item) => item.toJson()).toList(),
      };

  factory _StoredKeyRing.fromJson(Map<String, dynamic> json) {
    final keysRaw = json['keys'] as List<dynamic>? ?? <dynamic>[];
    final keys = keysRaw
        .map((item) => _StoredKeyRecord.fromJson(item as Map<String, dynamic>))
        .toList();

    if (keys.isEmpty) {
      throw Exception('Invalid chat keyring: no keys found.');
    }

    final currentKeyId = json['currentKeyId'] as String? ?? keys.first.keyId;

    return _StoredKeyRing(
      currentKeyId: currentKeyId,
      keys: keys,
    );
  }
}

class _StoredKeyRecord {
  const _StoredKeyRecord({
    required this.keyId,
    required this.privateSeedB64,
    required this.publicKeyB64,
    required this.createdAtMs,
  });

  final String keyId;
  final String privateSeedB64;
  final String publicKeyB64;
  final int createdAtMs;

  Future<SimpleKeyPair> toKeyPair(X25519 algorithm) {
    return algorithm.newKeyPairFromSeed(base64Decode(privateSeedB64));
  }

  Map<String, dynamic> toJson() => {
        'keyId': keyId,
        'privateSeedB64': privateSeedB64,
        'publicKeyB64': publicKeyB64,
        'createdAtMs': createdAtMs,
      };

  factory _StoredKeyRecord.fromJson(Map<String, dynamic> json) {
    return _StoredKeyRecord(
      keyId: json['keyId'] as String? ?? '',
      privateSeedB64: json['privateSeedB64'] as String? ?? '',
      publicKeyB64: json['publicKeyB64'] as String? ?? '',
      createdAtMs: (json['createdAtMs'] as num?)?.toInt() ?? 0,
    );
  }
}
