# Desarrollo

[Todas las guías](README.md) · [Construir y probar](#build-and-test) · [Traducción](#translating-the-app) · [AirMini](#checking-airmini-bluetooth-compatibility) · [API para clientes](#client-api) · [Lista de verificación](Review.md)

<a name="build-and-test"></a>

## Construir y probar

Abra OpenSnooze.xcodeproj en Xcode. La aplicación utiliza HealthKit. La aplicación iOS y la extensión de widget utilizan group.com.swiftyspiffy.OpenSnooze. La aplicación para Apple Watch integrada tiene el identificador de paquete com.swiftyspiffy.OpenSnooze.watchkitapp y necesita su propio perfil de firma para su distribución. XcodeGen regenera el proyecto a partir de project.yml cuando la lista de archivos o la configuración de compilación cambian. Solo los datos sintéticos deben estar en este repositorio.

Las ilustraciones en inglés usan las mismas vistas de SwiftUI que la app. Tras modificar un ejemplo, ejecuta el comando de [RenderExamples.swift](../../../Guides/RenderExamples.swift) en un Mac e incluye las imágenes actualizadas en el commit.

```sh
swift test
xcodebuild -project OpenSnooze.xcodeproj -scheme OpenSnooze -configuration Debug -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
xcodebuild -project OpenSnooze.xcodeproj -scheme OpenSnooze -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

Adaptamos el protocolo Bluetooth y el decodificador de resumen de AirSense a partir del código de Marcelo Oliveira de Araujo, con licencia MIT [hass-resmed-airsense proyecto](https://github.com/maroliar/hass-resmed-airsense/tree/01dae572e9fe0732905e11427fed826266f91354). La implementación de OpenSnooze en Swift utiliza BigInt 6.0.1, CryptoKit, CommonCrypto y Security. Consulte [avisos de terceros](../../../App/AirSenseNotices.txt). Las pruebas utilizan pares sintéticos, marcos encriptados, cambios de sesión, estado de monitoreo restaurado y fragmentos de resumen. Nunca incluya material de emparejamiento real ni capturas de terapia en el código.

Hemos desarrollado el lector Transcend Micro utilizando Swift y [Notas públicas del protocolo de sjbowden](https://github.com/sjbowden/transcend-mini-CPAP/blob/main/PROTOCOL.md). Ninguno de los lectores Bluetooth incluye un SDK del fabricante.

La capa de datos ha sido probada utilizando una instancia local de HMS-CPAP 9.1.1, con datos de prueba simulados, además de archivos ZIP de la cuenta myAir, informes en formato PDF y JSON, y capturas de Transcend Micro. Es necesario realizar pruebas de lectura directa por Bluetooth, integración con HealthKit, actualización de widgets y entrega de notificaciones en un dispositivo con la firma digital instalada.

<a name="translating-the-app"></a>

## Traduciendo la aplicación

La aplicación, la aplicación para el reloj y los widgets comparten [Localizable.xcstrings](../../../Localization/Localizable.xcstrings). La aplicación para iOS también utiliza [InfoPlist.xcstrings](../../../Localization/InfoPlist.xcstrings) para las solicitudes de permisos y [AppShortcuts.xcstrings](../../../Localization/AppShortcuts.xcstrings) para las frases de Siri.

Utilice literales de cadena de SwiftUI o `String(localized:)` para frases completas. Mantenga los identificadores, los campos de exportación y los nombres de los eventos estables. Para las etiquetas derivadas de valores almacenados, agregue una entrada manual y utilice `localizedTitle` o `localizedLabel` en el punto de visualización. Verifique el contexto antes de traducir términos como "fuga", "presión" y "sesión". Las traducciones iniciales fueron realizadas con asistencia de máquina y requieren revisión por hablantes nativos.

Para extraer nuevas cadenas de texto, compile el proyecto en Xcode. Ejecute estas comprobaciones desde la raíz del proyecto, utilizando Python 3.9 o una versión posterior.

```sh
python3 tools/localization/validate_catalog.py
python3 -m unittest discover -s tools/localization
```

Para verificar las cadenas extraídas por el compilador y las traducciones en los tres paquetes incluidos, agregue `-derivedDataPath build` a la configuración de compilación de simulación de depuración anterior, y luego ejecute.

```sh
python3 tools/localization/validate_catalog.py \
    --stringsdata-root build/Build/Intermediates.noindex/OpenSnooze.build \
    --app build/Build/Products/Debug-iphonesimulator/OpenSnooze.app
```

Una herramienta de desarrollo opcional muestra las cadenas de la interfaz de usuario que no han sido traducidas, con `python3 tools/localization/translate_catalog.py`. Agregue `--language es --write` para redactar el texto en español faltante, utilizando una instancia local de Ollama que se ejecuta en `translategemma:12b`. Revise los borradores en Xcode antes de marcarlos como traducidos. Maneje las formas plurales, las solicitudes de permisos y las frases de Siri por separado. La aplicación utiliza únicamente las traducciones incluidas.

<a name="checking-airmini-bluetooth-compatibility"></a>

## Verificación de la compatibilidad Bluetooth de AirMini

En una compilación de depuración, seleccione **Ajustes → Dispositivos → AirMini → Verifique la compatibilidad Bluetooth**. La versión para la App Store ofrece capturas de pantalla, manuales e importación de archivos. Esta opción, que es opcional, utiliza Core Bluetooth. No permite importar datos de noches.

1. Después de su sesión, deje el AirMini encendido. Mantenga la conexión Bluetooth existente en la configuración. De lo contrario, presione el botón Bluetooth del AirMini y busque la luz azul parpadeante.
2. Toque **Encuentra mi AirMini**. Seleccione únicamente la máquina que reconozca. Si el nombre tiene seis dígitos, compárelos con el final del número de serie. Es posible que aparezcan otras máquinas ResMed. Cancela cualquier solicitud de emparejamiento inesperada.
3. OpenSnooze muestra los servicios y las propiedades características visibles para iOS, y luego cierra su propia conexión. No envía comandos a la máquina, ni lee valores de las características, ni se suscribe a actualizaciones. **Vea detalles técnicos** muestra el texto exacto disponible a través de **Compartir los resultados de las comprobaciones**. Compartir es opcional. El informe contiene el método de descubrimiento, los UUID de los servicios y las características, y las propiedades. Omite nombres, identificadores del dispositivo, anuncios y datos del sueño.

El [Manual del AirMini, páginas 27–28](https://document.resmed.com/en-us/documents/products/machine/airmini/user-guide/airmini_user-guide_amer_eng.pdf#page=27) enumera la radio BT121 y el protocolo GATT. [Apple admite el protocolo GATT tanto a través de la tecnología Classic como de la tecnología LE](https://developer.apple.com/videos/play/wwdc2019/901/). Se conocen [Implementaciones de AirMini](https://github.com/ananthb/airsupply/blob/main/docs/protocol.md) dispositivos que utilizan Bluetooth serial o iAP2 para la transmisión de datos de terapia. Actualmente, no existe una correspondencia verificada entre las características de GATT y los registros de terapia.

La verificación busca anuncios cercanos y conexiones del sistema que coincidan con los servicios seleccionados. [FD56](https://www.bluetooth.com/wp-content/uploads/Files/Specification/HTML/Assigned_Numbers/out/en/index-en.html) identifica a ResMed. [1A700001](https://github.com/plusmalias/rfwatch/blob/60abc7f6fcdc7b0f0e523eefb97a1b124aaf049c/core/src/main/resources/devices/uuid128.tsv#L125) es una sugerencia comunitaria no verificada. Ninguna de las dos identifica un modelo específico. La presencia de un par "escribir y notificar/indicar" en un servicio no estándar requiere investigación, pero no permite establecer la compatibilidad del protocolo. Un resultado negativo es concluyente porque iOS puede filtrar servicios y la verificación omite nombres de dispositivos no reconocidos.

## Versión de desarrollo Bluetooth para AirMini

El proyecto estándar excluye el protocolo del accesorio AirMini y sus dependencias del SDK. Para pruebas de hardware local, genere el proyecto separado con `xcodegen generate --spec project-airmini.yml` y utilice el esquema OpenSnooze en OpenSnoozeAirMini.xcodeproj, seleccionando la opción "Debug". Utilice el proyecto estándar para la distribución a través de TestFlight y la App Store. [Documentación de accesorios externos de Apple](https://developer.apple.com/documentation/externalaccessory) explica la autorización del fabricante. Confirme la aprobación MFi de ResMed y revise las declaraciones de cifrado antes de distribuir el soporte para accesorios.

El proyecto de desarrollo utiliza [AirMiniKit](https://github.com/psychoticbeef/AirMiniKit) 0.1.0 y [libairmini](https://github.com/psychoticbeef/libairmini) a través de Accesorios Externos de iOS y com.resmed.rpc. Consulte el [licencias](../../../AirMiniDevelopment/AirMiniNotices.txt). OpenSnooze utiliza directamente el transporte y el envoltorio del dispositivo. Almacena las claves de reconexión en el llavero local cuando está disponible un identificador de accesorio estable. No guarda la clave de cuatro dígitos ni los mensajes sin formato.

Después de una sesión, cierre la aplicación AirMini, abra **AirMini → Leer a través de Bluetooth**, presione el botón Bluetooth del dispositivo y selecciónelo en el selector de iOS. La primera vez que se conecta, ingrese los cuatro dígitos que se encuentran en la parte posterior del dispositivo ([Guía para iOS de ResMed](https://document.resmed.com/documents/products/machine/airmini/patient-ehelp/airmini_patient-ehelp-ios_row_eng.pdf#page=8)). Mantenga la pantalla abierta. OpenSnooze solicita hasta 30 días de datos de eventos de la mascarilla, eventos respiratorios, presión de un minuto y fugas. Cierra la conexión antes de la revisión y descarta las transferencias interrumpidas. No se muestran controles de terapia.

<a name="client-api"></a>

## API para clientes

Solo los archivos de distribución creados con el equipo y el identificador de paquete oficiales de OpenSnooze pueden usar la API de producción. En versiones de desarrollo, simuladores y bifurcaciones con su propia configuración de firma, los contadores anónimos permanecen desactivados y solo se puede obtener una vista previa de los comentarios. Para probar los envíos en local, utiliza el transporte de prueba de `SupportTests.swift`.

El servicio se mantiene de forma independiente en opensnooze.app. Ambas solicitudes utilizan JSON a través de HTTPS, sin cookies, credenciales, identificadores de cliente persistentes ni redirecciones. Una respuesta exitosa debe ser HTTP 204 o una respuesta 2xx con `{"accepted":true}`. Otras respuestas, incluyendo HTML, no son válidas. Un código de error 413 solicita al remitente que acorte el informe o elimine la imagen.

| Punto final POST | Cuerpo |
| --- | --- |
| `https://opensnooze.app/api/metrics` | `version`, `build` y `counts` con totales distintos de cero para `launches`, `samplesOpened`, `importsSaved` y `errors`, además de 17 categorías de pantalla y 11 categorías de problemas definidas en `AppCount`. Los conteos se almacenan temporalmente en la memoria durante un máximo de un minuto y se eliminan cuando la aplicación pasa a segundo plano. Los lotes con errores se descartan. |
| `https://opensnooze.app/api/feedback` | `category` (problema, idea, pregunta, otro) y `message`. Un problema conocido se puede enviar sin necesidad de escribir. Para las respuestas, agregue solo `email`. Sin un correo electrónico, los campos opcionales son `context` (pantalla, problema), `app` (versión, compilación, sistema), `recentScreens`, `developerLogs` (hasta 2.000 pasos revisados), `logs` (eventos de diagnóstico revisados con tiempos transcurridos, etiquetas corregidas, tipo de destino, estado HTTP, código de error de red y tiempo de reintento) y `screenshotJPEG` (Base64, hasta 1600 píxeles en el lado más largo y 3 MB antes de la codificación). |

El servicio utiliza la dirección de red almacenada en memoria para limitar el uso. Solo conserva los totales de uso diarios durante 365 días, agrupados por versión y compilación para los cuatro contadores originales, y a través de todas las compilaciones para cada nueva categoría. Los comentarios son independientes y caducan después de 90 días. Revise las declaraciones de privacidad de la aplicación en relación con estos procesos antes del lanzamiento. El manifiesto de privacidad incluido registra el uso de las preferencias de la aplicación. Las pruebas utilizan un transporte inyectado y cargas útiles sintéticas.

[Todas las guías](README.md)

---

<p align="center">
  <a href="../../../Guides/Development.md">English</a>&nbsp; <a href="../../bg/Guides/Development.md">Български</a>&nbsp; <a href="../../de/Guides/Development.md">Deutsch</a>&nbsp; <strong>Español</strong>&nbsp; <a href="../../fr/Guides/Development.md">Français</a>&nbsp; <a href="../../it/Guides/Development.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Development.md">日本語</a><br>
  <a href="../../ko/Guides/Development.md">한국어</a>&nbsp; <a href="../../pt/Guides/Development.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Development.md">Русский</a>&nbsp; <a href="../../fi/Guides/Development.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Development.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Development.md">简体中文</a>
</p>
