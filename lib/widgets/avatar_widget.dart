import 'package:flutter/material.dart';
import 'package:maskify/core/services/firestore_service.dart';
import 'package:maskify/widgets/avatar_selector_widget.dart'; // For MaskifyAvatars

class AvatarWidgetParams {
  final String? userId;
  final String? username;
  final String? avatar;
  final double size;
  final bool showUsername;
  final VoidCallback? onTap;

  const AvatarWidgetParams({
    this.userId,
    this.username,
    this.avatar,
    this.size = 80,
    this.showUsername = false,
    this.onTap,
  });
}

class AvatarWidget extends StatefulWidget {
  final AvatarWidgetParams params;

  const AvatarWidget({super.key, required this.params});

  @override
  State<AvatarWidget> createState() => _AvatarWidgetState();
}

class _AvatarWidgetState extends State<AvatarWidget> {
  String _avatarId = 'ghost';
  String _username = 'User';

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void didUpdateWidget(covariant AvatarWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.params.userId != widget.params.userId ||
        oldWidget.params.avatar != widget.params.avatar ||
        oldWidget.params.username != widget.params.username) {
      _loadUserData();
    }
  }

  Future<void> _loadUserData() async {
    final rawAvatar = widget.params.avatar;
    final rawUsername = widget.params.username;

    if (rawAvatar != null && rawAvatar.isNotEmpty) {
      if (!mounted) return;
      setState(() {
        _avatarId = MaskifyAvatars.mapLegacyAvatar(rawAvatar);
        _username = rawUsername ?? _username;
      });
      return;
    }

    if (widget.params.userId != null && widget.params.userId!.isNotEmpty) {
      final user = await FirestoreService.instance.getUser(
        widget.params.userId!,
      );
      if (user != null && mounted) {
        setState(() {
          _avatarId = MaskifyAvatars.mapLegacyAvatar(user.avatar);
          _username = user.username;
        });
      }
    } else if (rawUsername != null && mounted) {
      setState(() {
        _username = rawUsername;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget avatar = Hero(
      tag: 'avatar-${widget.params.userId ?? widget.params.username}',
      child: MaskifyAvatarWidget(avatarId: _avatarId, size: widget.params.size),
    );

    if (widget.params.onTap != null) {
      avatar = GestureDetector(onTap: widget.params.onTap, child: avatar);
    }

    if (!widget.params.showUsername) {
      return avatar;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        avatar,
        const SizedBox(height: 8),
        Text(
          _username,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
