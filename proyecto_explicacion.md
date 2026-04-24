# Documentación del Proyecto: Galería Advance Android

Esta aplicación es una solución robusta y premium para la gestión de medios en dispositivos Android. No solo permite visualizar imágenes y videos, sino que integra funcionalidades avanzadas de seguridad, organización y productividad.

## Arquitectura del Proyecto

El proyecto sigue una estructura modular y reactiva basada en el patrón de **Provider** para la gestión de estado.

### Componentes Principales

1.  **Modelos (`lib/models/`)**:
    *   `MediaItem`: La entidad principal que encapsula archivos del dispositivo, soportando imágenes, videos, PDFs y documentos de oficina.
2.  **Servicios (`lib/services/`)**:
    *   `StorageService`: Maneja el escaneo físico de carpetas en Android (DCIM, Pictures, Downloads, WhatsApp) y la manipulación de archivos (mover, copiar, eliminar).
    *   `WallpaperService`: Permite establecer imágenes como fondo de pantalla de forma nativa.
3.  **Proveedores (`lib/providers/`)**:
    *   `GalleryProvider`: Actúa como el cerebro de la app, filtrando medios en tiempo real, gestionando la selección múltiple y sincronizando las vistas de Favoritos, Bóveda y Papelera.
4.  **Pantallas (`lib/screens/`)**:
    *   **Home**: Hub central con navegación por pestañas.
    *   **Pinterest View**: Implementación de una grilla asimétrica (`MasonryGridView`) para una estética moderna.
    *   **Bóveda Privada**: Pantalla de seguridad con soporte biométrico y PIN.
    *   **Creador de Collages**: Herramienta interactiva para combinar fotos en una sola imagen.

## Funcionalidades Destacadas

### 1. Vista Tipo Pinterest (Nuevo)
Se ha implementado una vista de grilla "staggered" que rompe la monotonía de la cuadrícula estándar, permitiendo que las imágenes conserven proporciones visuales más interesantes, similar a la experiencia de Pinterest.

### 2. Bóveda de Seguridad (Integridad Corregida)
La bóveda ahora cuenta con un flujo de autenticación real. Al intentar acceder a la pestaña de Bóveda, el usuario debe autenticarse (Biometría o PIN). Una vez desbloqueado, puede gestionar fotos privadas que se mueven a un directorio oculto de la aplicación.

### 3. Papelera de Reciclaje "Soft-Delete"
Los archivos eliminados no se pierden al instante; se trasladan a una carpeta de reciclaje local. Desde allí, el usuario puede restaurarlos a sus carpetas originales (`DCIM`, `Pictures`) o eliminarlos de forma permanente.

### 4. Creador de Collages Mejorado
Permite seleccionar fotos de la galería local o cargar imágenes extras mediante el selector de sistema. Los collages resultantes se guardan directamente en la carpeta de descargas del dispositivo.

## Requisitos de Ejecución
- Dispositivo Android (versión mínima 8.0).
- Permisos de Fotos/Videos concedidos en el primer arranque.
- Dependencias: `provider`, `flutter_staggered_grid_view`, `local_auth`, `image_picker`, `video_player`, `pdfx`.
