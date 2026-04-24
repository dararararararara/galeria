# 📸 Galería - App de Galería para Android

Una aplicación completa de galería para Android con todas las funcionalidades que necesitas para gestionar tus fotos, videos y documentos PDF.

## ✨ Características

### 🖼️ Visualización de Medios
- **Fotos**: Visualiza imágenes con zoom interactivo
- **Videos**: Reproductor de video integrado con controles
- **PDFs**: Visor de documentos PDF con navegación por páginas

### 📁 Organización
- **Vista de Grid**: Configurable de 2 a 6 columnas
- **Álbumes/Carpetas**: Navega por carpetas o ve todos los archivos juntos
- **Favoritos**: Marca tus archivos preferidos
- **Selección múltiple**: Selecciona varios archivos para acciones en lote

### 🔒 Bóveda Privada
- **Protección con PIN**: Configura un PIN de 4-6 dígitos
- **Huella digital**: Autenticación biométrica (si tu dispositivo lo soporta)
- **Archivos seguros**: Mueve archivos sensibles a la bóveda protegida

### 🗑️ Papelera de Reciclaje
- **Recuperación**: Restaura archivos eliminados
- **Borrado definitivo**: Elimina archivos permanentemente cuando lo necesites
- **Vaciar papelera**: Limpia todos los archivos de la papelera de una vez

### 🎨 Interfaz Moderna
- **Material Design 3**: Interfaz limpia y moderna
- **Modo oscuro**: Compatible con modo oscuro del sistema
- **Navegación intuitiva**: Bottom navigation para acceso rápido

## 🚀 Instalación y Configuración

### Requisitos Previos
1. **Flutter SDK** (versión 3.11.4 o superior)
2. **Android Studio** instalado y configurado
3. **Android SDK** configurado
4. **Dispositivo Android** o emulador

### Pasos de Instalación

1. **Clona el repositorio** (si aún no lo tienes):
   ```bash
   cd /Users/cstait/galery
   ```

2. **Instala las dependencias**:
   ```bash
   flutter pub get
   ```

3. **Configura Android Studio**:
   - Abre Android Studio
   - Ve a Tools → SDK Manager
   - Asegúrate de tener instalados:
     - Android SDK Platform (API 33 o superior)
     - Android SDK Build-Tools
     - Android SDK Command-line Tools
     - Android Emulator (si quieres usar emulador)

4. **Configura un dispositivo Android**:
   
   **Opción A: Dispositivo Físico**
   - Activa las opciones de desarrollador en tu teléfono
   - Habilita la depuración USB
   - Conecta el teléfono por USB
   
   **Opción B: Emulador**
   - Abre Android Studio → AVD Manager
   - Crea un nuevo dispositivo virtual
   - Inícialo

5. **Ejecuta la aplicación**:
   ```bash
   flutter run
   ```

## 📱 Uso de la App

### Navegación Principal

La app tiene 5 secciones en la barra de navegación inferior:

1. **Todas**: Muestra todos los archivos de medios
2. **Álbumes**: Organiza archivos por carpetas
3. **Favoritos**: Tus archivos marcados como favoritos
4. **Bóveda**: Archivos protegidos con contraseña/huella
5. **Papelera**: Archivos eliminados (recuperables)

### Funcionalidades Principales

#### Configurar Columnas
- Toca el ícono de grid (⊞) en la barra superior
- Selecciona entre 2-6 columnas

#### Selección Múltiple
- Mantén presionado un archivo para entrar en modo selección
- Selecciona varios archivos
- Usa la barra inferior para acciones en lote

#### Mover a la Bóveda
1. Selecciona archivos
2. Toca el menú (⋮) → "Mover a bóveda"
3. La primera vez configura un PIN o huella digital

#### Eliminar Archivos
1. Selecciona archivos
2. Toca el ícono de eliminar
3. Elige:
   - **Mover a papelera**: Recuperable
   - **Eliminar permanentemente**: Solo en papelera

#### Restaurar desde Papelera
1. Ve a la sección Papelera
2. Selecciona archivos
3. Toca "Restaurar" y elige la ubicación

## 🔧 Configuración de Permisos

La app solicita automáticamente los siguientes permisos:
- Leer almacenamiento externo
- Escribir almacenamiento externo  
- Leer imágenes/videos
- Cámara (para futuras funcionalidades)
- Huella digital (para la bóveda)

## 📂 Estructura del Proyecto

```
lib/
├── main.dart                          # Punto de entrada
├── models/
│   └── media_item.dart               # Modelo de archivos
├── providers/
│   └── gallery_provider.dart         # Gestión de estado
├── screens/
│   ├── home_screen.dart              # Pantalla principal
│   ├── photo_viewer_screen.dart      # Visor de fotos
│   ├── video_player_screen.dart      # Reproductor de video
│   ├── pdf_viewer_screen.dart        # Visor de PDF
│   ├── trash_screen.dart             # Papelera
│   └── vault_security_screen.dart    # Seguridad de bóveda
├── services/
│   └── storage_service.dart          # Servicio de almacenamiento
├── widgets/
│   └── gallery_grid.dart             # Widget de grid
└── utils/
    └── helpers.dart                   # Utilidades
```

## 🛠️ Tecnologías Utilizadas

- **Flutter**: Framework UI
- **Provider**: Gestión de estado
- **photo_view**: Zoom en imágenes
- **video_player + chewie**: Reproducción de video
- **pdfx**: Visualización de PDFs
- **local_auth**: Autenticación biométrica
- **flutter_secure_storage**: Almacenamiento seguro
- **permission_handler**: Gestión de permisos

## 🐛 Solución de Problemas

### Error: "Unable to locate Android SDK"
- Instala Android Studio
- Configura la ruta del SDK: `flutter config --android-sdk /ruta/al/sdk`

### Error: "Permission denied"
- Asegúrate de otorgar permisos en el dispositivo
- Ve a Configuración → Apps → Galería → Permisos

### La app no encuentra archivos
- Verifica que hay archivos en DCIM/Pictures
- Los permisos de Android 13+ son más restrictivos

### Build falla
```bash
flutter clean
flutter pub get
flutter run
```

## 📝 Funcionalidades Futuras

- [ ] Edición básica de fotos (recortar, rotar)
- [ ] Compartir archivos
- [ ] Búsqueda de archivos
- [ ] Ordenar por fecha/tamaño/nombre
- [ ] Vista de calendario
- [ ] Respaldo en la nube
- [ ] Modo slideshow
- [ ] Miniaturas optimizadas

## 📄 Licencia

Este proyecto es de uso personal.

## 👨‍💻 Desarrollo

Para contribuir o modificar:

```bash
# Verificar problemas
flutter analyze

# Ejecutar tests
flutter test

# Build de release
flutter build apk --release

# Build de appbundle para Play Store
flutter build appbundle
```

## 📞 Soporte

Si encuentras problemas:
1. Revisa la sección de solución de problemas
2. Verifica que Flutter esté correctamente configurado
3. Ejecuta `flutter doctor` para ver el estado

---

**¡Disfruta tu Galería! 🎉**
