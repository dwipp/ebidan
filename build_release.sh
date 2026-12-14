#!/bin/bash
flutter build appbundle \
  --release \
  --flavor prod \
  --dart-define=APP_ENV=prod
