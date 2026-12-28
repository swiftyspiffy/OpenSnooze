# Guías para el día a día

[Todas las guías](README.md)

<a name="morning-notification"></a>

## Aviso de la mañana

OpenSnooze puede utilizar el final de la terapia como una señal de despertar. No puede determinar si está despierto o simplemente tomando un descanso. Aquí le mostramos cómo configurar un mensaje de aviso diez minutos después de que su dispositivo AirSense 11 se detenga.

<img src="Images/morning.png" width="384" alt="Después de que finaliza una sesión, se selecciona la opción &quot;Esperar&quot;. El tiempo de espera es de diez minutos. Se verifican la duración y la puntuación.">

1. [Conecte su dispositivo AirSense 11](Machines.md#airsense-11-pairing). Bajo **Ajustes → Dispositivos → AirSense 11**, active **Mantener conexión**. Activa **Guardar noches automáticamente** si también deseas guardar el informe en el historial.
2. Abra **Ajustes → Notificaciones → Resumen del sueño**. Elija **Después de que finalice una sesión de terapia**, configure **Esperar** en **0 horas, 10 minutos** y seleccione los días que desee.
3. Encienda **Mostrar mis datos** y seleccione **Duración**, **Puntuación**, **AHI** o **Fuga de aire** para ver sus resultados. Mantenga el título predeterminado para un saludo matutino o agregue sus propias palabras. Toque **Ocultar todo** para ocultar los números en su pantalla de bloqueo.
4. Toque **Enviar esta vista previa como prueba**. Si se le solicita, permita las notificaciones. Revise el texto y, a continuación, toque **Activar**. Realizar una prueba por sí sola no modifica el programa.

Si vuelve a iniciar la terapia durante el período de espera, OpenSnooze cancelará el resumen pendiente. Si seleccionó lecturas específicas, OpenSnooze solicitará a la máquina que las proporcione. Si la máquina aún está generando el informe, es posible que vea la cantidad de terapia que OpenSnooze ha registrado si seleccionó la opción **Duración**. Deje la notificación en el Centro de Notificaciones para permitir que las lecturas tardías la reemplacen silenciosamente.

**¿Prefiere un mensaje instantáneo?** Elija **Ajustes → Notificaciones → Sesión finalizada** y escriba un mensaje corto sin números. Omita esta opción si solo desea el resumen retrasado.

**¿Importar informes?** Elija **Después de guardar un informe** en **Resumen del sueño**. El temporizador se inicia cuando guarda, incluso si importa los datos por la tarde. Puede seleccionar un tiempo de espera de cero minutos.

<a name="scheduled-reports"></a>

## Informes programados

<img src="Images/schedule.png" width="384" alt="Se selecciona una hora específica, que en este caso es las 8:00 AM los martes y viernes.">

- **Martes y viernes por la mañana.** Abra **Ajustes → Notificaciones → Resumen del sueño → En un tiempo determinado**. Configure **8:00 AM** y toque los botones correspondientes a los días hasta que solo estén seleccionados el martes y el viernes. Active **Mostrar mis datos** si lo desea, elija sus parámetros, y luego toque **Activar** o **Guardar cambios.**.
- **Un resumen semanal.** Abra **Ajustes → Notificaciones → Resumen de 7 días**. Seleccione solo el día lunes, elija una hora y actívelo. El resumen muestra los promedios de las lecturas disponibles de los últimos siete días.

Utilice **Agregar resumen** o **Añadir resumen** para mantener horarios separados para los días de semana y los fines de semana, cada uno con sus propias configuraciones. Toque un horario para editarlo o eliminarlo. Una entrega sin un informe válido se omite.

<a name="equipment-reminders"></a>

## Recordatorios de equipo

<img src="Images/supplies.png" width="384" alt="Un recordatorio para los domingos a las 9:00 AM para que revise su máscara, tubo y suministros.">

1. Abrir **Ajustes → Notificaciones → Cuidado del equipo**.
2. Elija un día y una hora, por ejemplo, el domingo por la mañana. Escriba un recordatorio como "Verificar la mascarilla, el tubo y los suministros".
3. Intente **Enviar esta vista previa como prueba**, luego toque **Activar**.

Si su informe importado muestra fechas de reemplazo futuras, abra **Equipo → Fechas de reemplazo** y toque **Recordar la fecha de vencimiento** para la pieza que desea. Toque **Recuerdo de cancelación** para detener el proceso.

<a name="ask-siri"></a>

## Pregúntale a Siri

<img src="Images/siri.png" width="384" alt="Con las funciones de acceso directo activadas, diga &quot;Siri, léeme mi última noche en OpenSnooze&quot;.">

1. Guarde un informe real y abra **Ajustes → De un vistazo**. Encienda **Atajos**.
2. En un lugar privado, diga "Siri, léeme mi última noche en OpenSnooze". Desbloquee su dispositivo si se le solicita.
3. Escuche atentamente la fecha primero. El acceso directo muestra la última noche registrada del dispositivo seleccionado. No inicia una nueva sincronización.

Para ingresar un solo número, utilice **Obtenga las últimas mediciones nocturnas** en Apple Shortcuts y seleccione una unidad de medida, como **Tiempo de tratamiento en minutos**.

<a name="sleep-stages"></a>

## Fases del sueño

<img src="Images/stages.png" width="384" alt="En este ejemplo, una interrupción en la terapia coincide con el tiempo de vigilia entre dos periodos de sueño profundo (Core sleep).">

1. Abra **Noche** y seleccione una fecha que contenga datos de sueño en Apple Health.
2. Toque **Fases del sueño** y permita el acceso de lectura a los datos del sueño si se le solicita. Si ocultó la tarjeta, abra **Noche → … → Personalizar noche** y muéstrela nuevamente.
3. Si aparece **Origen**, seleccione la aplicación o el dispositivo que desea comparar. Busque la fila **Terapia** que se encuentra junto a las etapas del sueño.

La sección de terapia requiere que se registren las horas de inicio y fin. Un total diario por sí solo no puede indicar cuándo se utilizó la mascarilla. Si no aparecen etapas, verifique la fecha y el acceso al sueño en la aplicación Salud de este dispositivo. [Sincronización cercana](Devices.md#sync-iphone--ipad) deja muestras de Apple Health en el dispositivo original.

## Objetivo semanal

**Historial → Objetivo semanal** Elige la duración y el número de noches para los siete días que terminan en la fecha seleccionada. Las noches sin datos, incompletas, estimadas o solapadas quedan sin determinar. Tu puntuación y el objetivo del PDF no cambian.

<a name="missing-night"></a>

## Noche faltante

En **Ajustes → Notificaciones → Informe faltante**, seleccione una hora que sea posterior a su hora habitual de despertar. Toque el recordatorio para verificar la conexión. La verificación utiliza la fecha de ayer y actualiza la próxima semana de recordatorios cuando abre la aplicación.

Si falta un informe, compara **Última comprobación** y **Última noche guardada** para el equipo previsto. Pulsa **Comprobar de nuevo** para volver a intentarlo.

<img src="Images/missing.png" width="384" alt="La última conexión fue hoy, pero la última sincronización fue ayer. Busque la opción &quot;Ver los últimos 14 días&quot; en la pantalla de AirSense.">

1. Si utiliza más de una máquina, seleccione **Ajustes → Dispositivos → Mostrar noches de → Todos los dispositivos**. Verifique las fechas cercanas a la fecha que esperaba. Un informe nocturno puede incluir la fecha en que se acostó.
2. Para AirSense 11, abra **Ajustes → Conexión y actividad**. Compare **Último contacto** con **Última sincronización**. El simple hecho de haber tenido contacto reciente no significa que se haya guardado un nuevo informe. Busque **AirSense noches guardadas** en **Actividad reciente**.
3. Con el dispositivo inactivo y cerca, abra **Ajustes → Dispositivos → AirSense 11**. Reconéctelo si es necesario, toque **Leer los últimos 14 días**, revise las fechas y toque **Guardar noches**.
4. Si la función "Noche" está activa en su iPhone pero no aparece en su iPad, abra ambas aplicaciones cerca una de la otra y toque **Sincronizar ahora** en **Ajustes → Sincronización iPhone y iPad**. Deje la máquina conectada al iPhone.

Para otros dispositivos, [Verifique el método de importación](Machines.md#getting-data-in). Si la noche aún no se ha registrado, [Enviar comentarios](Privacy.md#help-and-feedback) con lo que has intentado. Omita detalles personales y resultados del sueño. Revise cualquier registro antes de enviarlo. Para recibir una respuesta por correo electrónico, active **Me gustaría una respuesta por correo electrónico** y envíe un mensaje de texto sin formato.

<a name="appointment-report"></a>

## Informe de cita

<img src="Images/appointment.png" width="384" alt="Seleccione &quot;30d&quot; y establezca la fecha de finalización. Toque &quot;Informe&quot; y luego &quot;Compartir PDF&quot;.">

1. Si tiene varias máquinas, abra **Ajustes → Dispositivos**. Elija una máquina o **Todos los dispositivos** para ver un historial combinado.
2. Abra **Historial**, seleccione **30d** y toque **Fin** para elegir la última fecha.
3. Además de **Noches registradas**, toque **informe**. Verifique **Desde**, **A través de** y el número de noches registradas. Un rango de 30 días puede incluir periodos sin uso.
4. Toque **Compartir PDF** y seleccione **Guardar en archivos** o un destinatario de confianza.

La primera página muestra promedios, gráficos de uso y gráficos de eventos. Las páginas siguientes muestran datos individuales por fecha, con un asterisco junto a las noches incompletas. El documento PDF contiene información personal. Es un resumen independiente. Si necesita un informe de cumplimiento oficial, verifique qué formatos acepta el destinatario.

**Historial → Informe → Combinar todos los equipos en el PDF** Incluye los nombres de todos los equipos, el uso y las fechas sin datos. Si faltan horarios o hay solapamientos, se usa el registro más largo. Un registro ausente no equivale a un cero registrado.

<a name="backup-and-restore"></a>

## Copia de seguridad y restauración

<img src="Images/backup.png" width="384" alt="Guardar informe seleccionado · Exportar a formato JSON y guardar en archivos. Restaurar importando desde archivos. Mantenga el archivo privado.">

1. Si tiene varias máquinas, seleccione una de ellas en **Ajustes → Dispositivos**. Realice una copia de seguridad de cada máquina por separado para conservar las lecturas originales en caso de que las fechas se superpongan.
2. Abra **Ajustes → Informes y archivos → Exportar y compartir → Informe seleccionado · JSON**. Elija **Guardar en archivos** y una ubicación privada que usted controle. Repita el proceso para cada dispositivo, utilizando nombres de archivo diferentes.
3. En el nuevo dispositivo, seleccione **Importar desde Archivos**. Revise las fechas y la máquina de destino. Si ve **Enviar esta noche a mi hogar inteligente**, desactívelo para mantener la restauración privada. Toque **Guardar noches** para cada archivo.
4. Compare las fechas más tempranas y más recientes con el dispositivo anterior antes de eliminar cualquier dato. Configure las conexiones, recordatorios y opciones de compartir por separado en el nuevo dispositivo.

Mantenga estos archivos privados. Las exportaciones no están encriptadas. Un archivo CSV contiene los totales diarios y un archivo PDF es para su lectura. Utilice JSON para restaurar informes detallados.

---

<p align="center">
  <a href="../../../Guides/Daily.md">English</a>&nbsp; <a href="../../bg/Guides/Daily.md">Български</a>&nbsp; <a href="../../de/Guides/Daily.md">Deutsch</a>&nbsp; <strong>Español</strong>&nbsp; <a href="../../fr/Guides/Daily.md">Français</a>&nbsp; <a href="../../it/Guides/Daily.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Daily.md">日本語</a><br>
  <a href="../../ko/Guides/Daily.md">한국어</a>&nbsp; <a href="../../pt/Guides/Daily.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Daily.md">Русский</a>&nbsp; <a href="../../fi/Guides/Daily.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Daily.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Daily.md">简体中文</a>
</p>
