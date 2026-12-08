#!/bin/bash
# Quick start script for Maskify testing

echo "🚀 Starting Maskify Testing Build..."
echo ""

# Clean project
echo "📦 Cleaning project..."
flutter clean > /dev/null 2>&1

# Get dependencies
echo "📥 Getting dependencies..."
flutter pub get > /dev/null 2>&1

# Check analysis
echo "🔍 Checking code analysis..."
dart analyze lib/main.dart || exit 1

echo ""
echo "✅ All checks passed! App is ready for testing."
echo ""
echo "🚀 To run the app, choose one:"
echo ""
echo "Option 1 - Run on Android Emulator:"
echo "  flutter run"
echo ""
echo "Option 2 - Run on Chrome Web:"
echo "  flutter run -d chrome"
echo ""
echo "Option 3 - Run with specific device:"
echo "  flutter devices            (list devices)"
echo "  flutter run -d <device-id>"
echo ""
