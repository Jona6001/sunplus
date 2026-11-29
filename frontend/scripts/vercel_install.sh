#!/usr/bin/env bash
# Instala Flutter en el build de Vercel (Vercel no trae Flutter).
# Lo ejecuta Vercel como "installCommand" (ver frontend/vercel.json).
#
# Versión de Flutter: variable FLUTTER_VERSION en Vercel (por defecto la del proyecto).
set -euo pipefail

FLUTTER_VERSION="${FLUTTER_VERSION:-3.50.0}"
FLUTTER_DIR="$PWD/.flutter"

# Flutter usa unzip para descargar el SDK de Dart. La imagen de Vercel usa dnf.
if ! command -v unzip >/dev/null 2>&1; then
  echo "→ Instalando unzip"
  dnf install -y unzip
fi

if [ ! -x "$FLUTTER_DIR/bin/flutter" ]; then
  echo "→ Descargando Flutter $FLUTTER_VERSION"
  git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$FLUTTER_DIR"
fi

export PATH="$FLUTTER_DIR/bin:$PATH"
flutter config --no-analytics >/dev/null
flutter --version
flutter pub get
