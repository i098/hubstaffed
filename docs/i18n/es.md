# Hubstaffed

[English](../../README.md) · [العربية](ar.md) · [中文](zh.md) · [Español](es.md) · [Français](fr.md) · [Русский](ru.md)

Hubstaffed es una aplicación nativa para la barra de menús de macOS, escrita en Swift.
Permite programar el inicio y la parada del cronómetro de Hubstaff o recibir un recordatorio para iniciarlo.
Es un proyecto independiente que no incluye la aplicación oficial ni cuenta con el respaldo de Hubstaff.

## Instalar sin compilar

En un Mac con chip de Apple y macOS 13 o posterior, instala [Hubstaff](https://hubstaff.com/download) e inicia sesión.
[Descarga el DMG](https://github.com/i098/hubstaffed/releases/latest/download/Hubstaffed-arm64.dmg), ábrelo, arrastra Hubstaffed a Aplicaciones y expulsa la imagen.
La aplicación tiene una firma local y Apple no la ha notarizado.
Consulta [la verificación y el primer inicio](../../setup.md#install-the-dmg).
Para ocultar el cronómetro gris, activa **Settings… → Hide Hubstaff’s menu bar timer**.
Hubstaff seguirá visible en el Dock.

## Instalación desde el código fuente

### 1. Comprueba el Mac

Abre Terminal y ejecuta estos comandos:

```sh
uname -m
sw_vers -productVersion
```

Necesitas un Mac con chip de Apple (`arm64`) y macOS 13 o posterior.
No necesitas `sudo`, Homebrew, la versión completa de Xcode ni claves de API.

### 2. Instala las herramientas de línea de comandos de Apple

```sh
xcode-select --install
```

Completa la instalación en la ventana que se abre.
Si ya tienes las herramientas, pasa directamente a comprobar la ruta, Git y el compilador de Swift:

```sh
xcode-select -p
git --version
xcrun swiftc --version
```

### 3. Prepara Hubstaff

[Descarga Hubstaff para Mac](https://hubstaff.com/download) e instálalo en `/Applications/Hubstaff.app`.
Abre Hubstaff, inicia sesión y selecciona un proyecto o una tarea donde tengas permiso para registrar horas.
Cierra otras herramientas que controlen el cronómetro, pero deja Hubstaff abierto.

Comprueba el estado del cronómetro desde Terminal:

```sh
'/Applications/Hubstaff.app/Contents/MacOS/HubstaffCLI' status
```

No publiques el resultado, ni siquiera en un informe de error.

### 4. Instala Hubstaffed

```sh
git clone https://github.com/i098/hubstaffed.git
cd hubstaffed
bash scripts/install.sh
```

El instalador compila la aplicación, la guarda en `~/Applications/Hubstaffed.app` y la abre.
Activa **Start at login** para abrir la aplicación al iniciar sesión.
Guarda tus ajustes en **Saved configurations**.
**Restore Defaults…** solo deja activa la opción de ocultar el cronómetro de la barra de menús y conserva las configuraciones guardadas.

Activa **Keep Hubstaff in the background on start** para iniciar el cronómetro sin abrir la ventana de Hubstaff.
Si ya está en marcha, volver a iniciarlo no lo reinicia.
**Tracked this week** compara las horas registradas con tu **Weekly target**.
Aparece **Unavailable** si Hubstaff no tiene un límite semanal local para la organización o el proyecto activo.

## Configura el horario

Haz clic en el cronómetro de la barra de menús y elige **Settings…**.
La interfaz está en inglés y la programación está desactivada de forma predeterminada.

- **Start time**: elige **Start timer** para iniciar el cronómetro, **Remind me** para recibir un aviso u **Off** para no hacer nada.
- **End time**: elige **Stop timer** para detener el cronómetro u **Off** para dejarlo como está.

Activa **Weekdays only** para excluir los fines de semana.
Se admiten turnos que terminan después de medianoche.
Puedes elegir un margen de hasta 60 minutos con precisión de un segundo, inicialmente en cero.
Ajusta cada margen por separado o pon ambos a `0` para respetar las horas exactas.

## Display Utility (opcional)

Esta función está desactivada de forma predeterminada.
El inicio en segundo plano también puede requerir el permiso de accesibilidad.
Pulsa **Open System Settings** para concederlo si confías en la aplicación y vuelve a Hubstaffed o pulsa **Check Again**.
[Guía de permisos con captura de pantalla](../../setup.md#accessibility)
Mientras el cronómetro está en marcha, puede mover el puntero sin hacer clic si detecta actividad reciente del teclado.
No guarda las teclas que pulsas.

Otra opción permite aceptar automáticamente **Keep Idle Time** para que Hubstaff conserve los periodos de inactividad como tiempo registrado.
Antes de activar estas funciones, obtén el consentimiento necesario y comprueba que tu organización las permita.
Revisa las horas registradas para no contabilizar tiempo que no hayas trabajado.

## Si algo falla

- **No aparece el cronómetro:** abre `~/Applications/Hubstaffed.app` desde el Finder.
- **El comando `status` falla:** comprueba la ruta de Hubstaff, la sesión y el proyecto seleccionado en la aplicación oficial.
- **El cronómetro no se inicia a la hora prevista:** revisa el día, el margen de inicio y la opción **Start time**.
  **Remind me** solo envía un aviso.

## Actualización y desinstalación

Para actualizar, ejecuta estos comandos desde la carpeta `hubstaffed`:

```sh
git pull --ff-only
bash scripts/install.sh
```

Para desinstalar, ejecuta desde la misma carpeta:

```sh
bash scripts/uninstall.sh
```

El script elimina Hubstaffed y su agente, pero conserva tus preferencias y no detiene el cronómetro de Hubstaff.

## Estructura y documentación

- [Sources](../../Sources/): código Swift de Hubstaffed y Display Utility.
- [scripts](../../scripts/): `bash scripts/build.sh` genera `.build/Hubstaffed.app` sin instalarla.
- [Tests](../../Tests/): ejecuta las pruebas sin conexión con `bash scripts/test.sh`.
- [docs](../): guías y traducciones.
- [.github](../../.github/): plantillas y flujos de trabajo automatizados.

En inglés: [instalación detallada](../../setup.md) · [uso](../usage.md) · [arquitectura](../architecture.md) · [cómo contribuir](../../CONTRIBUTING.md) · [cómo comunicar una vulnerabilidad](../../SECURITY.md).

La [licencia MIT](../../LICENSE) permite usar, modificar y distribuir el código si conservas los avisos de autoría y de licencia.
