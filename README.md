
name: Emmanuel APAFA Android

on:
  workflow_dispatch:
  push:
    branches:
      - principal

jobs:
  build:
    runs-on: ubuntu-latest

    steps:
      - name: Descargar proyecto
        uses: actions/checkout@v4

      - name: Instalar Java
        uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: '17'

      - name: Instalar Flutter
        uses: subosito/flutter-action@v2
        with:
          channel: stable

      - name: Generar plataforma Android
        run: flutter create --platforms=android --org pe.emmanuel.apafa .

      - name: Instalar dependencias
        run: flutter pub get

      - name: Compilar aplicación
        run: flutter build apk --release

      - name: Guardar instalador APK
        uses: actions/upload-artifact@v4
        with:
          name: Emmanuel-APAFA-Android
          path: build/app/outputs/flutter-apk/app-release.apk
          if-no-files-found: error
