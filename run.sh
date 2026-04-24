#!/bin/bash

# Script para ejecutar la app de Galería

echo "📸 Galería - Ejecutando app..."
echo ""

# Verificar si hay un dispositivo conectado
echo "📱 Verificando dispositivos..."
DEVICES=$(flutter devices 2>&1 | grep -E "(android|ios)" | wc -l)

if [ "$DEVICES" -eq 0 ]; then
    echo "❌ No se encontraron dispositivos Android conectados."
    echo ""
    echo "Opciones:"
    echo "1. Conecta un dispositivo Android por USB"
    echo "2. Crea un emulador en Android Studio:"
    echo "   - Abre Android Studio"
    echo "   - Tools → Device Manager → Create Device"
    echo "   - Selecciona un dispositivo y descarga una imagen del sistema"
    echo "   - Inicia el emulador"
    echo ""
    echo "3. Luego ejecuta: flutter run"
    exit 1
fi

echo "✅ Dispositivo encontrado"
echo ""

# Ejecutar la app
echo "🚀 Ejecutando app..."
flutter run
