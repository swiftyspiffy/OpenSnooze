# Equipos e importación de datos

[Todas las guías](README.md) · [Importar un informe](#getting-data-in) · [AirSense 11](#airsense-11-pairing) · [AirMini](#airmini) · [DreamStation 2](#dreamstation-2) · [Múltiples dispositivos](#multiple-machines) · [Manuales de los equipos](Hardware.md)

<a name="getting-data-in"></a>

## Obtención de datos

Desde un informe guardado, utilice **Ajustes → Dispositivos** para conectar un dispositivo o **Ajustes → Informes y archivos → Importar desde Archivos** para abrir un archivo.

**¿Ha seleccionado el archivo incorrecto?** Abra **Ajustes → Informes y archivos → Deshacer última importación** para restaurar los informes anteriores de este dispositivo. La función de "deshacer" se mantiene hasta que se cierra la aplicación o cambian los registros guardados de la máquina. También elimina las entradas de equipos de las máquinas que se hayan añadido mediante esa importación. Las copias que ya se hayan enviado o sincronizado no se pueden recuperar y podrían sincronizarse nuevamente.

Si no ve su dispositivo, aplicación o tipo de archivo, toque **Solicitar** en **Dispositivos compatibles** o **Apps y archivos compatibles** en la pantalla de bienvenida. Introduzca la marca y el modelo, o el nombre del software, y revise su solicitud antes de enviarla.

- **AirSense 11 a través de Bluetooth**. Elija **Dispositivos compatibles → AirSense 11** en la pantalla de inicio o **AirSense 11** en **Ajustes → Dispositivos** o en la sección de Equipamiento. Esta conexión de solo lectura funciona directamente desde el teléfono o el iPad. Lea el [Instrucciones de emparejamiento](#airsense-11-pairing) antes de conectarse.
- **ResMed AirMini**. Seleccione **Dispositivos compatibles → AirMini** en la pantalla de bienvenida o **AirMini** en **Ajustes → Dispositivos** o en la sección de Equipamiento. Revise una captura de pantalla del panel de control o introduzca los datos de una noche. Elija **Importar desde Archivos** para exportar un archivo JSON de airmini-sync.
- **ZIP de la cuenta de myAir**. Solicite una copia de sus datos de cuenta desde myAir. Guarde el archivo ZIP original en la carpeta "Archivos". En OpenSnooze, toque **Ajustes → Informes y archivos → Importar desde Archivos**, elija el archivo ZIP sin descomprimirlo, revise las fechas y los conteos, y luego toque **Guardar noches**. Seleccione **Exportación de la cuenta de myAir** dentro de **Dispositivos** para ver sus puntuaciones por separado. El archivo ZIP contiene más detalles diarios que el archivo PDF.
  - OpenSnooze lee el uso diario, el AHI (eventos por hora), las puntuaciones y los puntos de myAir, el número de máscaras utilizadas, los percentiles de fugas, los logros y las rachas disponibles. Se muestran las noches archivadas con el número de usos registrados. Se omiten los registros eliminados y los días sin uso. El AHI no indica el momento exacto de cada evento.
  - Solo se leen las tablas de terapia en su dispositivo. Los detalles de la cuenta, los identificadores de la máquina y otros registros de salud quedan excluidos. Guardar el historial en formato ZIP no activará una nueva alerta nocturna ni un envío a un sistema de hogar inteligente. Reimportar el mismo archivo ZIP actualizará las mismas fechas. Si también importó un archivo PDF, las noches registradas tienen prioridad sobre las estimaciones del gráfico.
- **Informes de myAir**. En el sitio web de myAir, abra **Biblioteca**, descargue el archivo PDF en inglés **Informe de terapia para el sueño** y guárdelo en la carpeta "Archivos". En OpenSnooze, elija **Ajustes → Informes y archivos → Importar desde Archivos** o **Importar desde Archivos** en la pantalla de bienvenida. Revise las fechas, toque **Compruebe los resúmenes PDF** y luego **Guardar noches**. El archivo PDF original de una página se mostrará en su dispositivo. No se admiten escaneos ni copias bloqueadas. Los informes JSON de la versión 1 compatibles también funcionan.
  - Seleccione el archivo "myAir PDF" en **Dispositivos** y ábralo **Historial → myAir PDF resúmenes** para ver las cifras impresas de 30, 90 y 365 días. Las estimaciones de uso diario se basan en hasta 365 días de datos representados en barras. Los eventos diarios por hora (AHI) se muestran solo para los últimos 30 días. Los días sin registro de uso se omiten. El archivo PDF no proporciona los horarios individuales de los eventos, la fuga diaria ni las puntuaciones nocturnas.
  - OpenSnooze verifica las posiciones y los totales del gráfico antes de la importación. Guarda los datos y los resúmenes sin copiar su archivo PDF, nombre o número de serie. En **Todos los dispositivos**, los datos registrados de una noche tienen prioridad sobre las estimaciones del archivo PDF para esa fecha. Las estimaciones del archivo PDF no activan las funciones de "hogar inteligente".
- **[HMS-CPAP / CpapDash](https://github.com/hms-homelab/hms-cpap)**. Elija **HMS-CPAP**, introduzca la dirección directa del servidor, seleccione la zona horaria utilizada por el panel de control y toque **Obtener y revisar**. Puede descargar hasta 365 resúmenes diarios recientes y hasta 90 noches de datos detallados. El cliente lee sesiones, eventos, señales, datos vitales y comparaciones opcionales con myAir. No modifica el servidor. Una sesión en vivo o una noche parcial puede cambiar en la próxima actualización. Las filas que solo contienen datos de oximetría se excluyen.
- **Transcend Micro**. Importe una captura Bluetooth de Transcend o seleccione **Transcend Micro** desde la pantalla de bienvenida, **Ajustes → Dispositivos** o Equipo. Después de su sesión, cierre MySleepDash y siga los pasos ilustrados. Con el dispositivo Micro conectado, verifique la luz que se encuentra sobre el botón Bluetooth. Si es blanca, presione el botón brevemente. Si es verde, significa que un dispositivo ya está conectado. Cuando es azul, toque **Buscar mi Micro** y seleccione su dispositivo. Consulte la sección [Micro manual, páginas 12–14](https://cdn.shopify.com/s/files/1/0670/0272/8513/files/104149-Rev-F.pdf#page=12). Permanezca en la pantalla mientras lee el registro. Verifique la compatibilidad en su modelo y firmware antes de utilizar Bluetooth. Solo solicita los datos R01 y R02. Las sesiones completadas se agrupan por hora de inicio, desde el mediodía local hasta el mediodía siguiente. La fuga total incluye la válvula de la mascarilla. La estadística de fuga nocturna utiliza el percentil 95 de los promedios positivos de cinco minutos. El resumen en la nube de MySleepDash contiene totales por período y no puede restaurar eventos nocturnos.
- **Archivos de OpenSnooze**. Importe una copia de seguridad completa en formato JSON o un archivo CSV nocturno de OpenSnooze. Revise la fuente, el rango de fechas y el dispositivo de destino antes de guardar.

Un servidor HMS debe ser accesible directamente. Utilice una fuente HTTPS directa con un certificado de confianza para iOS. El protocolo HTTP está bloqueado, incluso en redes locales. La aplicación no acepta credenciales en las URL, redirecciones, rutas ni tokens de acceso de Home Assistant. Tampoco instala ni configura una integración de Home Assistant.

<a name="airsense-11-pairing"></a>

## Emparejamiento de AirSense 11

**Verifique primero la conexión existente.** El [Integración Bluetooth con la comunidad AirSense](https://github.com/maroliar/hass-resmed-airsense) indica que la máquina recuerda un único emparejamiento. El emparejamiento de OpenSnooze puede desconectar myAir, otro dispositivo iOS o Home Assistant, e interrumpir automatizaciones. Si depende de esa conexión, utilice la importación de archivos o HMS-CPAP en su lugar. La simple búsqueda no modifica el emparejamiento.

1. Toque la pantalla de AirSense para activarla. El [Símbolo de Bluetooth en la esquina superior derecha](https://document.resmed.com/documents/products/machine/airsense-11/user-guide/398291_airsense-11_user-guide_amer_multi.pdf#page=10) indica que un dispositivo está conectado. Si desea cambiar de dispositivo, cierre primero la aplicación conectada o suspenda su conexión Bluetooth.
2. En OpenSnooze, toque **Buscar mi AirSense** y seleccione su dispositivo. Confirme la conexión solo si está listo para reemplazar la conexión existente. Cuando se le solicite, ingrese los cuatro dígitos que muestra el dispositivo, incluyendo cualquier cero inicial. Si el código no aparece, intente **+ Más → Aplicación myAir** en **Conectividad** ([Ayuda para el emparejamiento de ResMed](https://www.resmed.com/en-us/products/cpap/machines/airsense-11/)). Si el dispositivo muestra un mensaje sobre videos de ajuste de la mascarilla, toque **OK**. Si aún no aparece ningún código, cancele en OpenSnooze e intente de nuevo.
3. Para una importación única, seleccione **Leer los últimos 14 días** y revise las fechas. Las lecturas manuales se añaden al historial de esta configuración. Utilice **Volver a conectar** para lecturas posteriores.
4. Para usar la aplicación durante la noche, encienda **Mantener conexión**. Puede tocar **Listo** para cambiar de aplicación o bloquear la pantalla. OpenSnooze le pide al sistema iOS que se reconecte a este dispositivo cuando vuelve a estar dentro del alcance. Seleccione **Desconectar y detener la escucha** para finalizar el monitoreo, incluyendo los guardados automáticos. **Olvidar emparejamiento** elimina la clave local.
5. Encienda **Guardar noches automáticamente** para verificar si hay nuevas lecturas después de que finalice la terapia. Para enviar los resultados, seleccione el destino y los campos en **Casa inteligente** y active **Enviar después de cada guardado**. **Sesión iniciada** y **Sesión finalizada** son interruptores independientes. Ninguno de ellos incluye mediciones.

<img src="Images/airSense.png" width="384" alt="Para los guardados automáticos, tanto la opción &quot;Mantener conexión&quot; como la opción &quot;Guardar noches automáticamente&quot; están activadas.">

OpenSnooze verifica el dispositivo antes de guardar la información de emparejamiento y el identificador Bluetooth local en el llavero de este dispositivo. La opción "Mantener conectado" permite acceder a la información de emparejamiento después del primer desbloqueo, incluso cuando el dispositivo está bloqueado. Desactivar esta opción restaura la configuración que solo permite el acceso cuando el dispositivo está desbloqueado. La función de "Monitoreo" guarda el estado de la sesión más reciente, la temporización y las lecturas pendientes junto con la información de emparejamiento. Los códigos, las claves, los identificadores de historial local y los mensajes Bluetooth sin formato se excluyen de las exportaciones.

Después de una interrupción, la máquina podría estar aún escribiendo la última sesión. OpenSnooze solicita tres días de resúmenes, verifica si existe un intervalo de uso de la mascarilla completado y ignora las transferencias incompletas, las lecturas obsoletas y las interrupciones duplicadas. Intenta de nuevo con retrasos progresivos mientras iOS lo permite, y vuelve a verificar el trabajo pendiente en los siguientes reinicios o cuando vuelva a abrir la aplicación, hasta un máximo de ocho intentos en un día. Iniciar otra sesión cancela la lectura pendiente. Si los resultados siguen sin estar disponibles, intente **Leer los últimos 14 días**. Un día de informe puede seguir estando marcado como parcial hasta que se cierre.

**Dormir hasta después del mediodía.** AirSense registra los datos en intervalos de minutos completos. Si un intervalo de la máscara termina en el minuto 11:59 a.m. o al mediodía, y el siguiente informe comienza en el minuto del mediodía, OpenSnooze los agrupa en la noche original. Solo se cuentan los minutos registrados. Esto también funciona para informes previamente guardados sin necesidad de una nueva sincronización. Solo el primer intervalo se mueve, por lo que las sesiones posteriores permanecen en su fecha original. La línea de tiempo, el uso, el número de máscaras y la puntuación estimada reflejan el cambio. Cuando el segundo informe contiene solo la continuación, las tasas de eventos se ponderan por minutos. Si incluye otra sesión, las tasas diarias de la máquina permanecen con sus fechas originales. Los percentiles de fuga y las lecturas detalladas siempre utilizan el día de registro original. Las copias de seguridad en formato JSON y la sincronización del dispositivo conservan los días de registro originales de la máquina.

Los ajustes automáticos conservan fechas anteriores del mismo dispositivo y zona horaria. Después de volver a conectar mientras la aplicación está abierta o al volver a la pantalla principal, un dispositivo inactivo también puede recuperar datos hasta 14 días, con un intervalo de 15 minutos entre cada verificación exitosa. Las transferencias incompletas y los intervalos no cerrados se omiten. La recuperación no reproduce las transiciones en tiempo real. Una última noche modificada que finalizó en el día anterior aún puede activar las acciones seleccionadas después del guardado.

Abra **Ajustes → Conexión y actividad** para ver el enlace de AirSense, la última sincronización, el número de reintentos y los últimos 2000 eventos locales. Establezca una duración mínima para el inicio o permita una breve pausa antes de enviar la orden de detener. Por defecto, la sesión empieza de inmediato y se permiten 5 minutos de pausa. Si reanuda la terapia antes de que termine ese plazo, el temporizador continúa sin contar la pausa. Una transición retrasada requiere otra observación del dispositivo. Una confirmación que se retrase más de 90 segundos omitirá la rutina. Para HMS, el tiempo se basa en el intervalo de sondeo en primer plano.

Active **Lecturas en directo** para solicitar la presión de la mascarilla, la fuga, la frecuencia respiratoria, el volumen tidal y la ventilación minuto cada cinco segundos durante la terapia. Los valores desaparecen después de una interrupción o desconexión y se marcan como obsoletos después de 20 segundos. Este flujo de datos experimental es independiente de los resúmenes nocturnos. Puede aumentar el consumo de batería. Por defecto, estas lecturas son temporales.

Para las noches futuras, active **Ajustes → Conexión y actividad → Lecturas en directo → Guardar gráficos nocturnos**. Manténgase conectado durante la terapia y sincronice posteriormente. OpenSnooze almacena hasta 36 horas de datos en la memoria, con un máximo de una captura por minuto. Una sincronización guarda solo los datos de las sesiones registradas de esa conexión. Los gráficos almacenados se incluyen en las exportaciones JSON. Desactivar la grabación borra el búfer temporal. Esto deja intactos los gráficos previamente guardados. Las interrupciones pueden causar lagunas, y detener la aplicación antes de la sincronización puede provocar la pérdida de datos. Los resúmenes nocturnos no pueden reconstruir curvas de presión o fugas anteriores.

Al iniciarse, OpenSnooze se registra para usar la función de [restauración del estado de Core Bluetooth](https://developer.apple.com/documentation/technotes/tn3115-bluetooth-state-restoration-app-relaunch-rules). Si iOS recupera memoria, un evento de Bluetooth puede reiniciar la aplicación. Verifica la máquina guardada, abre una nueva sesión autenticada y se vuelve a registrar. Después de cerrar la aplicación forzosamente, vuelva a abrir OpenSnooze. Después de un reinicio, desbloquee el dispositivo primero. Una máquina desconectada, una aplicación suspendida o una red no disponible pueden retrasar o impedir la entrega de datos.

Los resúmenes incluyen información sobre el uso, los intervalos de uso de la mascarilla, los índices respiratorios, la fuga en L/min, la presión y otras mediciones disponibles. Las fechas utilizan el día de inicio del informe y la zona horaria guardada con esta configuración. OpenSnooze utiliza la zona horaria del historial correspondiente cuando está disponible; de lo contrario, utiliza la zona horaria del teléfono en la primera lectura. Si cambia la hora del dispositivo, verifique las fechas con la pantalla del propio dispositivo. Un día que aún está en curso se marca como "parcial". El resumen del dispositivo omite la puntuación myAir, los tiempos individuales de los eventos respiratorios y las formas de onda continuas.

## DreamStation 2

Puedes leer las sesiones finalizadas en el iPhone, el iPad o el Mac. La función es experimental y no muestra datos en tiempo real.

<img src="Images/dreamStation.png" width="308" alt="DreamStation 2 · PR BT · Verificar código de conexión">

**Emparejar puede reemplazar la conexión con DreamMapper u otro dispositivo. Puede buscar sin emparejar.**

1. Después de usar la máquina, cierre la aplicación DreamMapper y deje su DreamStation 2 conectada. En la configuración de la máquina, asegúrese de que el "Modo Avión" esté desactivado. [Philips (PDF)](https://www.documents.philips.com/assets/20210407/2b047b7271df4cc39229ad0301343b57.pdf#page=2)
2. **Ajustes → Dispositivos → DreamStation 2 → Encuentre mi DreamStation 2**. Seleccione su dispositivo DreamStation 2. Busque un nombre que comience con "PR BT".
3. **Emparejar y leer**. Confirme el código de seis dígitos que aparece en ambas pantallas en 30 segundos. Use el código de su máquina.
4. Mantenga esta pantalla abierta. Leer sesiones anteriores puede tardar unos minutos. Revisa las noches antes de guardar.

Se necesitan resúmenes de las sesiones. Los detalles son opcionales. Un registro de cumplimiento no compatible detiene la lectura. Las hipopneas alternativas se excluyen del IAH. La presión suministrada y la presión media del intervalo se muestran por separado. Si se interrumpe la lectura, vuelva a conectarse. Deshacer solo restaura los datos locales. El equipo puede haber avanzado su posición de lectura.

## AirMini

**Leer por Bluetooth** Después de la terapia, cierra la app AirMini y elige tu equipo. Si la lectura se interrumpe, vuelve a conectarte e inténtalo de nuevo. Las noches guardadas se conservan.

Las muestras de fuga de un minuto por Bluetooth se convierten de L/s a L/min. Compara la misma noche con el informe original. Los archivos JSON sin unidades se siguen interpretando en L/min.

**Comprobar estado del equipo** Opcional. Se leen la versión y los ajustes para mostrar el estado actual. No se guarda nada.

En la aplicación AirMini de ResMed, permita que el dispositivo se sincronice y luego seleccione una fecha en el [Panel de control](https://document.resmed.com/documents/products/machine/airmini/patient-ehelp/airmini_patient-ehelp-ios_row_eng.pdf#page=13). Tome una captura de pantalla que muestre la fecha, la puntuación y las cuatro filas de puntuación. En OpenSnooze, seleccione la captura de pantalla y revise cada campo antes de guardarla. Apple Vision lee las capturas de pantalla en inglés localmente. OpenSnooze solo guarda los valores que usted aprueba. Puede ingresar los números usted mismo para otros idiomas. Si la fecha no tiene el año, OpenSnooze sugiere una fecha solo cuando el día de la semana, el mes y el día coinciden con una noche de los últimos 30 días.

Guardar agrega o actualiza una fecha en el informe actual del panel de control de AirMini. Los demás dispositivos permanecen en **Ajustes → Dispositivos**. Una puntuación de ajuste de la mascarilla nunca se considera una tasa de fuga medida.

Para obtener más detalles, utilice **Importar desde Archivos** con el archivo [airmini-sync](https://github.com/adityachandak287/airmini-sync) sleep_data.json. OpenSnooze agrupa las sesiones de uso de la mascarilla completadas según la hora de inicio, desde el mediodía local hasta el mediodía siguiente. Calcula los eventos por hora a partir de los inicios registrados de apnea e hipopnea, y el tiempo transcurrido en esas sesiones. La estadística de fugas utiliza el percentil 95 de las muestras disponibles de un minuto. La presión, la fuga y los eventos respiratorios se muestran cuando están disponibles. No hay alertas de sesión en tiempo real para AirMini.

<a name="experimental-usage-log"></a>

### Importar registro de uso

Experimental. Elige un archivo de texto guardado de los comentarios de AirMini. Revisa las fechas y horas antes de guardar. Se omiten las fechas ya registradas en AirMini. El archivo puede contener números de serie y se lee en el dispositivo. Admite hasta 30 fechas. Solo se ha probado con datos simulados.

`2026-12-12 Usage: 6h 15m`

<a name="multiple-machines"></a>

## Múltiples dispositivos

<img src="Images/machines.png" width="384" alt="Para mostrar las noches desde, se ha seleccionado &quot;Todas las máquinas&quot; para visualizar tanto los datos de uso en casa como los de viaje.">

1. [Añadir o importar](#getting-data-in) Primero, agregue la máquina principal y luego agregue su máquina de viaje. En la revisión de importación, utilice **Guardar como otro dispositivo** si una coincidencia sugerida es en realidad un dispositivo diferente. Toque **Guardar noches**.
2. En **Ajustes → Dispositivos**, toque cada dispositivo y seleccione **Personalizar**. Pruebe "Hogar" con un icono de casa y "Viaje" con un icono de avión. Elija un color para cada uno. El icono y el color se guardarán en este dispositivo.
3. Bajo **Mostrar noches de**, seleccione **Todos los dispositivos** para ver ambos registros juntos. Elija una máquina específica para ver sus lecturas originales. La misma opción está disponible desde "Noche" e "Historial".

Las importaciones recientes conservan el historial existente. Los archivos de informes individuales más antiguos se leen al iniciar la aplicación. Los identificadores de emparejamiento de AirSense se almacenan localmente. Los informes con diferentes zonas horarias se mantienen separados para evitar que los viajes alteren una fecha registrada.

Todas las máquinas muestran una fila por fecha de informe. Las sesiones no superpuestas con intervalos completos se suman, y el índice de apnea-hipopnea (IAH) se pondera por minutos cuando ambas fuentes lo proporcionan. Las puntuaciones y los percentiles de fuga no se pueden reconstruir para una sesión nocturna dividida. Cuando los intervalos se superponen o la hora es desconocida, se muestra el informe más largo y se etiqueta como tal. Cuando una sesión de AirSense cruza el mediodía, un resumen de myAir correspondiente puede repetir los minutos que se trasladan a la noche anterior. Todas las máquinas cuentan esos minutos una sola vez cuando la línea de tiempo de Bluetooth confirma la división y los totales diarios originales coinciden. Elija una máquina individual para inspeccionar cualquiera de los informes originales. La fuga total y la fuga tienen tendencias separadas y nunca se promedian juntas.

Los historiales de AirSense se pueden volver a vincular después de un cambio de emparejamiento o una restauración de copia de seguridad. Esto requiere una coincidencia única con lecturas completas y temporizadas idénticas en al menos dos fechas, el mismo tipo de dispositivo y zona horaria, y sin lecturas conflictivas. Las fechas distintas y los gráficos guardados se conservan. Los duplicados existentes se verifican al cargar utilizando el emparejamiento actual. Los registros ambiguos y las nuevas importaciones que se guardan explícitamente como dispositivos separados permanecen separados.

[Todas las guías](README.md)

---

<p align="center">
  <a href="../../../Guides/Machines.md">English</a>&nbsp; <a href="../../bg/Guides/Machines.md">Български</a>&nbsp; <a href="../../de/Guides/Machines.md">Deutsch</a>&nbsp; <strong>Español</strong>&nbsp; <a href="../../fr/Guides/Machines.md">Français</a>&nbsp; <a href="../../it/Guides/Machines.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Machines.md">日本語</a><br>
  <a href="../../ko/Guides/Machines.md">한국어</a>&nbsp; <a href="../../pt/Guides/Machines.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Machines.md">Русский</a>&nbsp; <a href="../../fi/Guides/Machines.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Machines.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Machines.md">简体中文</a>
</p>
