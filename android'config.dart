
#!/bin/bash
set -e

# Step 1: Create pubspec.yaml
cat > pubspec.yaml <<'YAML'
name: sadaa
description: ذاتی استعمال کے لیے اردو آواز سے WhatsApp ڈرافٹ تیار کرنے والی ایپ
publish_to: "none"
version: 1.0.0+1

environment:
  sdk: ">=3.2.0 <4.0.0"

dependencies:
  flutter:
    sdk: flutter
  speech_to_text: ^7.5.0
  flutter_contacts: ^1.1.9+2
  permission_handler: ^12.0.1
  url_launcher: ^6.3.2

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^5.0.0

flutter:
  uses-material-design: true
YAML

# Step 2: Generate Android and iOS folders
flutter create --platforms=android,ios .

# Step 3: Install dependencies
flutter pub get

# Step 4: Build Android APK
flutter build apk --release
