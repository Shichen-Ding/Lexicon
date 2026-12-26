[English](../../README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · **Español** · [Русский](README.ru.md)

# <img src="../../pkgbuild/lexicon.svg" width="48" height="48" align="absmiddle" alt=""> Lexicat

Lexicat es un **diccionario de inglés de código abierto para ampliar tu vocabulario** en equipos con Windows, macOS o Arch Linux (incluido Omarchy). Guarda las frases que encuentres al leer junto a la acepción exacta de cada palabra y practica con tus propios ejemplos.

«A plane **takes off** from a runway.» Un avión despega de una pista. «A career **takes off** after a big break.» Una carrera despega tras una gran oportunidad. Lexicat guarda cada frase en una acepción distinta de *take off*. Así, cada pista de Meaning Match corresponde al significado que estás estudiando.

[Prueba 3 ejemplos en el navegador (en inglés)](https://shichen-ding.github.io/lexicat/#demo) · [Descargar](#descargar-lexicat) · [Primeros pasos](#guarda-tu-primera-frase) · [Práctica](#práctica) · [Sincronización y copias de seguridad](#sincronización-y-copias-de-seguridad) · [Compilación](#compilación) · [Informar de un problema](https://github.com/Shichen-Ding/lexicat/issues/new/choose)

![Lexicon 0.1.12 — Cuaderno con tres ejemplos de la primera acepción de «take off» y dos de la segunda](../../screenshot.png)

## Descargar Lexicat

Las descargas actuales aún llevan el nombre **Lexicon**. Tu cuaderno, tus ajustes y tu repositorio privado de sincronización se mantienen en su sitio.

> **¿Actualizas desde v0.1.x?** La versión 0.2.0 introdujo un nuevo formato de almacenamiento local. Antes de actualizar, cierra las ventanas de versiones anteriores, guarda una copia privada de tu perfil y etiqueta la revisión actual en el historial de la nube. Las versiones anteriores a 0.2.0 no pueden abrir un perfil migrado. Lee primero las [notas de la versión y la guía para volver a la versión anterior](../../docs/storage-v2.md).

| Plataforma | Descarga | Instalación |
| --- | --- | --- |
| Windows x64 | [ZIP de escritorio](https://github.com/Shichen-Ding/lexicat/releases/latest/download/Lexicon-Windows-x64.zip) | Extrae todo el archivo y ejecuta `lexicon.exe`. |
| macOS 14+ · Apple silicon / Intel | [DMG universal v0.2.3](https://github.com/Shichen-Ding/lexicat/releases/download/v0.2.3/Lexicon-macOS-universal.dmg) | Arrastra Lexicon a Aplicaciones. Esta versión experimental tiene una firma ad hoc y carece de certificación notarial de Apple. Gatekeeper puede bloquear el primer inicio. |
| Arch Linux / Omarchy x86-64 | [Paquete v0.2.4](https://github.com/Shichen-Ding/lexicat/releases/download/v0.2.4/lexicon-0.2.4-1-x86_64.pkg.tar.zst) | Ejecuta `sudo pacman -U ./lexicon-0.2.4-1-x86_64.pkg.tar.zst` en la carpeta de descarga. |
| Android | [APK experimental de v0.1.10](https://github.com/Shichen-Ding/lexicat/releases/download/v0.1.10/Lexicon-Android-universal.apk) | Descarga el APK en tu dispositivo y ábrelo para instalarlo. |

> **Arch Linux** — Si ya tienes instalado [AUR `lexicon`](https://aur.archlinux.org/packages/lexicon), que pertenece a otra aplicación, no instales este paquete encima. Ambos usan `/usr/bin/lexicon`.

Windows y Arch Linux reciben actualizaciones de parche. macOS recibe las versiones menores y mayores. Si una versión antigua ofrece una actualización sin DMG, usa el enlace para Mac de la tabla.

[Notas de la versión de escritorio v0.2.4](https://github.com/Shichen-Ding/lexicat/releases/tag/v0.2.4) · Consulta tu versión en **Settings → Updates**.

## Guarda tu primera frase

1. Abre **Dictionary**, busca *take off* y elige la acepción que describe el despegue de un avión.
2. Pulsa **+** junto a esa definición, escribe «The plane took off at dawn.» y selecciona **Save sentence**.
3. Abre **Wordbook** y selecciona *take off*. Despliega **My sentences** para volver a ver el ejemplo. Usa **+** para añadir otro.

Las consultas y sugerencias del diccionario usan servicios en línea. Tu cuaderno se queda en el dispositivo salvo que decidas sincronizarlo o exportarlo. Puedes guardar frases y jugar a Meaning Match sin una cuenta de IA.

## Práctica

Abre **Practice** para ver tu próximo objetivo. Cada palabra o expresión cuenta una sola vez, aunque guardes varias frases para ella.

| Ejercicio | Disponibilidad | Cómo funciona |
| --- | --- | --- |
| Redacción (Essay Writing) | Desde el principio | Guarda borradores, sigue las preguntas orientativas y compara versiones. |
| Escritura de frases (Sentence Writing) | 5 palabras distintas | Elige una palabra o saca una al azar. Escribe de memoria y consulta después la pista (**Hint**), el significado (**Meaning**) o los ejemplos (**Examples**). |
| Asociar significados (Meaning Match) | 20 palabras distintas | Elige entre tres palabras de tu cuaderno la que corresponde a la definición. |

Al desbloquear Sentence Writing, el contador comienza en **0/15** para las 15 palabras siguientes. La insignia **NEW** se mantiene hasta que abres el ejercicio por primera vez.

### Cómo jugar a Meaning Match

Selecciona una palabra y vuelve a pulsarla o presiona **Enter** para confirmar. Puedes cambiar de opción antes de responder. Cada bombilla revela una frase para esa opción. Después de responder, repasa las acepciones y pulsa **Next** cuando quieras continuar.

Si ya alcanzaste el objetivo y aún no hay preguntas, guarda frases para al menos tres palabras de la misma categoría gramatical con significados distintos. Prueba con tres sustantivos como *apple*, *chair* y *river*.

### Comentarios sobre tus textos

Configura DeepSeek u otro proveedor en **Settings → AI Model** para revisar frases, recibir orientación al redactar y usar otras herramientas de IA. El proveedor recibe el texto que envías a analizar. En Sentence Writing puedes revisar sugerencias, aplicar o deshacer cambios y consultar intentos anteriores en **History** o **My usage**. El historial de práctica se guarda en este dispositivo y no cuenta para alcanzar la categoría Gold. La orientación para redactar es experimental. Toma las estimaciones de puntuación del IELTS como referencia para practicar.

## Diccionario y cuaderno

- **Compara fuentes.** Alterna entre Wiktionary, Free Dictionary, WordNet y Cambridge. Usa el lápiz para reordenar, ocultar o recuperar pestañas. Dentro de cada categoría gramatical aparecen primero las acepciones con frases guardadas.
- **Explora una frase.** El icono de destellos junto al buscador pide al modelo de IA configurado que identifique expresiones en contexto. La varita junto a una definición permite reformularla. Elige Precise, Accessible o Simple en **Settings → Dictionaries**.
- **Busca palabras guardadas.** Busca por palabra, definición, frase o etiqueta. Ordena por fecha, orden alfabético, rareza o número de frases. Las palabras nuevas llevan la insignia **NEW** hasta que las abres.
- **Repasa las palabras Gold.** Guarda cinco frases para que una palabra pase a Gold. Selecciona **Gold** para filtrar la lista. En la vista compacta, pulsa el contador para activar o desactivar el filtro y usa **←** o **→** para desplazarte.

### Personaliza la barra lateral

Arrastra un icono para cambiarlo de posición o suéltalo en la papelera roja para ocultar el acceso directo sin perder datos. Pulsa **Esc** para cancelar o **Undo** para recuperar un acceso oculto. Abre **Settings → Appearance → Sidebar** para restaurar los accesos predeterminados.

Activa **Wordmap** y **Notepad**, ocultos de forma predeterminada, en **Settings → Lab**. Desde Lab también puedes abrir **Sentence timeline** para repasar ejemplos por fecha y **Essay guidance** para recibir ayuda con la redacción en Practice.

Los ajustes de apariencia también controlan el tamaño de letra, el color de acento y las animaciones. Si desactivas las animaciones, un punto en Practice indica que hay un ejercicio nuevo. En Omarchy, Lexicat puede adoptar el color de acento del sistema y el redondeo de las ventanas de Hyprland.

Para repetir el recorrido interactivo, abre **Settings → Developer → Notices** y elige **What’s New** para tu versión. Las vistas previas para desarrolladores pueden revelar sorpresas. Omite esta sección si prefieres descubrirlas a tu ritmo.

### Pronunciación en la versión de escritorio

En **Settings → Dictionaries → Pronunciation**, elige IPA (alfabeto fonético internacional, opción predeterminada), Simplified o Both para ver ambas formas. La transcripción simplificada aproxima los sonidos del inglés y marca el acento principal con mayúsculas. Las fichas existentes dan prioridad a la transcripción IPA del diccionario guardada en caché. Si la conversión de un sonido es dudosa, se conserva la transcripción original.

La pronunciación estadounidense sin conexión procede de [CMUdict](https://github.com/cmusphinx/cmudict/tree/74790861f652b15e4ac49015a90074ad62a27690) ([licencia](../../src/cmudict/LICENSE)). «US · by word» combina las pronunciaciones individuales del diccionario. La pronunciación puede variar al enlazar palabras o cambiar de acepción. Los diccionarios activos pueden aportar pronunciaciones que falten. Si fallan, la palabra solo se envía al proveedor configurado al pulsar **Estimate pronunciation with AI**. Las estimaciones se identifican y se guardan en una caché aparte.

## Sincronización y copias de seguridad

Abre **Settings → Data & Sync**. **Cloud sync** conecta tus dispositivos mediante GitHub. **Local data** permite importar, exportar o restaurar el cuaderno sin conexión.

### Conectar GitHub

1. El ZIP para Windows incluye GitHub CLI. En Arch Linux instala `github-cli`. En macOS instala GitHub CLI (`gh`).
2. Selecciona **Connect GitHub** y después **Sign in with GitHub**. Lexicat usa la cuenta activa de GitHub CLI o abre el navegador para iniciar sesión.
3. Conecta los demás dispositivos con la misma cuenta. Lexicat crea un repositorio privado llamado `lexicon-notebook` si hace falta.

Lexicat sincroniza el cuaderno y las consultas recientes al iniciarse, después de editar el cuaderno y cada minuto mientras está abierto. Pulsa **Sync now** para comprobar si hay cambios de inmediato. Los cambios sin conexión esperan hasta que GitHub esté disponible. **Disconnect** detiene la sincronización en este dispositivo y conserva el cuaderno y la sesión de GitHub CLI.

Si las versiones de una palabra difieren, elige cuál conservar. Cuando la sincronización vaya a eliminar muchas palabras o frases, **Review removals** muestra qué cambiaría en cada lado. Cancela para dejar los cambios pendientes.

Si Git está en el PATH, Lexicat mantiene una caché local con historial limitado y transfiere solo los cambios. Si Git no está disponible o falla la descarga, Lexicat transfiere el archivo completo mediante la API de GitHub. Las consultas recientes se sincronizan por separado. El historial de commits del repositorio privado conserva las versiones anteriores. El formato JSON compacto admite cuadernos de hasta 100 MiB. Actualiza todos los dispositivos antes de sincronizar cuadernos de más de 1 MiB.

### Trasladar un cuaderno manualmente

Elige **Export wordbook** en el dispositivo de origen e **Import wordbook** en el de destino para combinar entradas. La aplicación complementaria experimental para Android v0.1.10 incluye Dictionary, Wordbook y Calendar. Usa **Import Wordbook** en la vista Wordbook del móvil para cargar el archivo exportado.

### Copias locales del cuaderno

Lexicat conserva hasta 30 instantáneas diarias y 10 copias preventivas en este dispositivo. Comprueba el cuaderno al iniciarse y actualiza la instantánea tras 15 segundos sin cambios, tras cinco minutos de edición continua o al cerrar normalmente con cambios pendientes. Omite los datos sin cambios. También guarda una copia preventiva antes de sustituir un cuaderno, importar cambios, borrar palabras, modificar o eliminar frases y aplicar cambios de GitHub.

Abre **Settings → Data & Sync → Restore backup** y elige una instantánea o una exportación JSON anterior. En el móvil, usa el icono del historial del cuaderno. La restauración funciona sin conexión, sustituye todo el cuaderno, conserva el archivo anterior y pausa la sincronización con GitHub. Vuelve a conectarte para combinar los datos con los de la nube y resolver conflictos. Para añadir entradas al cuaderno actual, usa **Import wordbook**.

Las instantáneas incluyen todos los campos del cuaderno local, incluso los registros exclusivos del diccionario. Excluyen Notepad, Practice, las credenciales y los ajustes. En Linux se guardan en `~/.local/state/lexicon/backups/`. Los archivos `.json.br` contienen JSON comprimido con Brotli, una versión de formato y una suma de comprobación SHA-256. No están cifrados. Conserva una copia en otro dispositivo por si falla el disco.

## Atajos de teclado

Abre **Settings → Shortcuts** para modificar una combinación o restaurar los valores predeterminados. En el cuaderno, `↑` y `↓` pasan a la palabra anterior o siguiente y actualizan la ficha de definición.

| Tecla | Acción |
| --- | --- |
| `Enter` | Buscar o abrir la sugerencia resaltada |
| `Ctrl+L` / `/` | Situar el cursor en el buscador |
| `Ctrl+1`, `Ctrl+2`, `Ctrl+3`, `Ctrl+4` | Cambiar de diccionario |
| `↑` `↓` | Recorrer las sugerencias o las palabras del cuaderno |
| `Esc` | Cerrar las sugerencias, borrar la búsqueda o salir del campo |
| `R` | Reintentar una consulta fallida |
| `?` | Mostrar todos los atajos |
| `Q` / `Ctrl+Q` | Salir |

## Compilación

En Arch Linux u Omarchy necesitas `qmake6`, `make`, un compilador de C++17, Brotli (`brotli`), MessagePack C (`msgpack-c`), Zstandard (`zstd`) y Qt 6 con Qt Quick Controls. Para crear el paquete también necesitas CMake y las herramientas de empaquetado de Arch. Ejecuta estos comandos desde la raíz del repositorio. El último instala la aplicación y la deja disponible en el lanzador.

```sh
bin/build     # build/lexicon
bin/test      # compilar y ejecutar las pruebas sin pantalla
bin/install   # makepkg -fsi
```

## Guía del código fuente

Consulta la [guía de arquitectura](../../docs/architecture.md) para conocer el flujo de datos, los límites de almacenamiento y las pruebas de rendimiento.

| Área | Archivos |
| --- | --- |
| Interfaces de escritorio y Android | [Main.qml](../../src/Main.qml), [Mobile.qml](../../src/Mobile.qml) |
| Consultas y diccionarios | [backend.cpp](../../src/backend.cpp), [dictionary.cpp](../../src/dictionary.cpp) |
| Cuaderno y ejemplos guardados | [NotebookView.qml](../../src/NotebookView.qml), [SentenceNotes.qml](../../src/SentenceNotes.qml) |
| Práctica y generación de preguntas | [Practice.qml](../../src/Practice.qml), [MeaningMatch.js](../../src/MeaningMatch.js) |
| Almacenamiento local, copias de seguridad y sincronización | [notebookstore.cpp](../../src/notebookstore.cpp), [notebookbackup.cpp](../../src/notebookbackup.cpp), [githubsync.cpp](../../src/githubsync.cpp) |

El cuaderno local usa MessagePack comprimido con Zstandard. La [guía de almacenamiento y recuperación](../../docs/storage-v2.md) explica la estructura de los archivos, la migración y los comandos de recuperación sin conexión.

Los mecanismos que detectan cambios de tema y traducción en el escritorio en [theme.cpp](../../src/theme.cpp) y [translator.cpp](../../src/translator.cpp) se basan en Omacut (MIT, David Heinemeier Hansson).

## Fuentes del diccionario

Los datos proceden de [Wiktionary](https://en.wiktionary.org/) a través de [freedictionaryapi.com](https://freedictionaryapi.com/), de [dictionaryapi.dev](https://dictionaryapi.dev/) y de [WordNet](https://wordnet.princeton.edu/) mediante la [Datamuse API](https://www.datamuse.com/api/). Las definiciones de Cambridge se obtienen mediante la [API no oficial de Cambridge Dictionary](https://github.com/chenelias/cambridge-dictionary-api), cuya cobertura de expresiones puede diferir de la del sitio de Cambridge. Cada fuente conserva su propia licencia. El enlace al pie de la ventana abre la página de la fuente.

## Licencia

[MIT](../../LICENSE).
