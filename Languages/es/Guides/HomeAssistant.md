# Rutinas de Home Assistant

[Todas las guías](README.md) · [Subir las persianas por la mañana](#morning-shades) · [Comprobar las puertas al acostarme](#bedtime-door-check) · [Viaje](#keep-home-routines-off-when-traveling) · [Solución de problemas](#trace-a-missed-routine)

Estos ejemplos utilizan el componente **OpenSnooze integración** en Home Assistant. Su teléfono se comunica con su dispositivo AirSense 11 y le informa a Home Assistant cuándo comienza o termina la terapia. Puede mantener los resultados nocturnos y las mediciones en tiempo real en privado. Para una automatización de webhook existente, consulte [Webhooks de Home Assistant](SmartHome.md#home-assistant-webhooks).

<a name="connect-once"></a>

## Conéctese una vez

Verifique que el enlace de emparejamiento comience con `https://`. Para un enlace HTTP más antiguo, consulte [Dirección segura](#secure-address).

Si su teléfono ya aparece en la sección **OpenSnooze** de Home Assistant y tiene un destino guardado en la aplicación, omita los pasos 2 y 3.

1. En su teléfono, [Conecte su dispositivo AirSense 11](Machines.md#airsense-11-pairing) y active **Mantener conexión**. Abra **Ajustes → Conexión y actividad** y busque **Escuchando cambios de sesión** antes de acostarse.
2. En Home Assistant, [Instale la integración](https://github.com/swiftyspiffy/hass-opensnooze#install) si es necesario. Abra **Ajustes → Dispositivos y servicios → Añadir integración → OpenSnooze**. ¿Ya ha agregado su teléfono? Seleccione el icono de engranaje que aparece junto a él, y luego **Mostrar código de emparejamiento**.
3. En OpenSnooze, abra **Ajustes → Casa inteligente → Home Assistant → Código de escaneo QR**. Escanee el código que aparece en otra pantalla o pegue la dirección. Mantenga esta información confidencial. Verifique la dirección, toque **Guardar conexión** y complete la configuración en Home Assistant.
4. Abra su destino guardado en OpenSnooze. Bajo **Eventos en vivo**, active **Sesión iniciada** y **Sesión finalizada**. Deje la función de sesión del teléfono **Notificaciones** desactivada si no desea una alerta separada.
5. Si las rutinas existentes responden a las pruebas, utilice una entrada y un destino OpenSnooze separados para practicar. Elija **Eventos de prueba → Prueba de conexión → Envía el evento de prueba**. En Home Assistant, consulte la entrada del teléfono OpenSnooze **Actualización**. Verifique si hay una nueva marca de tiempo y el tipo de evento `test`. El indicador **conectado** rastrea Bluetooth de forma independiente.

**Pruebe primero con un mensaje.** Una sesión simulada puede ejecutar rutinas reales. Ambas guías a continuación comienzan con la verificación de la conexión y una notificación.

<a name="secure-address"></a>

## Dirección segura

Si aparece el mensaje "**Pausado**", sus rutinas no recibirán actualizaciones hasta que guarde una dirección segura.

1. Verifique el código de emparejamiento en Home Assistant. Utilice una dirección HTTPS para el mismo servidor de Home Assistant, accesible desde su teléfono con un certificado de confianza. Una dirección HTTP local puede aparecer si Home Assistant no tiene configurada una URL interna segura.
2. Pida a la persona que administra su servidor la dirección segura. No se limite a cambiar las letras en el enlace antiguo. Mantenga la ruta privada original `/api/webhook/…` y nunca comparta el código con otro sitio.
3. En **Ajustes → Casa inteligente**, seleccione el destino y **Editar nombre o dirección**. Pegue el enlace seguro completo, verifique el host y guarde. Cambiar la dirección borra los mensajes en cola y cambia los identificadores de la máquina. Verifique cualquier rutina que se dirija a una sola máquina.
4. Desactive las acciones reales antes de usar **Eventos de prueba → Prueba de conexión**. Verifique la recepción en Home Assistant y, a continuación, vuelva a activar solo las rutinas que desee.

<a name="when-home-assistant-opens-but-updates-are-missing"></a>

## Cuando Home Assistant se abre, pero faltan actualizaciones

Si OpenSnooze muestra **Entrega no confirmada**, Home Assistant respondió, pero no indicó si recibió el evento. Verifique la hora de **Actualización** de su teléfono en Home Assistant antes de intentar de nuevo. Si creó la automatización de webhook usted mismo, revise su registro en su lugar. Es posible que ya se haya ejecutado.

**¿Usando Tailscale?** Mantenga la dirección HTTPS actual. En su iPhone o iPad, puede emparejar el dispositivo utilizando un código de seis dígitos.

1. En Home Assistant, abra **Ajustes → Dispositivos y servicios → OpenSnooze**. Toque el icono de engranaje que se encuentra junto a su dispositivo. Elija **Permitir dispositivos Tailscale → Emparejar y verificar la conexión**. Mantenga esa página abierta.
2. En tres minutos, abra su destino guardado en OpenSnooze. Toque **Eventos de prueba → Prueba de conexión → Envía el evento de prueba**.
3. Introduzca los seis dígitos de OpenSnooze en Home Assistant, luego seleccione **Aprobar dispositivo**. Envíe una segunda verificación y busque un **Actualización** con el tipo de evento `test`.

Si su aplicación no muestra un código, [Elija el dispositivo por nombre o introduzca la dirección](https://github.com/swiftyspiffy/hass-opensnooze#using-tailscale). Home Assistant necesita ver la dirección propia del dispositivo. **Revisar o eliminar los dispositivos aprobados** le permite detener el acceso de Tailscale para un dispositivo perdido o reemplazado.

**¿Está utilizando Home Assistant Link?** Si tiene una suscripción, puede enviar datos a través de Nabu Casa. En el menú de configuración, seleccione **Home Assistant Cloud (Link)**, actívelo y guarde. Abra el menú de configuración nuevamente y elija **Mostrar código de emparejamiento en la nube**. Escanee ese código privado en OpenSnooze y guarde. Realice una prueba de conexión. Desactive el acceso a la nube en el mismo menú para desactivar la dirección. La opción de red doméstica permanece disponible.

Estas opciones requieren la versión 0.3.0 o posterior de la integración OpenSnooze.

<a name="recover-a-missed-night"></a>

## Recuperar una noche de tratamiento perdida

Utilice un destino compatible con la versión 0.4.0 o posterior de [OpenSnooze integración](https://github.com/swiftyspiffy/hass-opensnooze). Un webhook de automatización directa puede ejecutar acciones en cualquier mensaje.

1. Abra **Ajustes → Casa inteligente**, seleccione su destino de Home Assistant y toque **Reproducir noche anterior**.
2. Verifique la máquina, la fecha y las horas de inicio y fin registradas. Toque **Noche registrada** para seleccionar otra fecha. Solo están disponibles los informes guardados con intervalos completos.
3. Deje **Ejecutar rutinas en vivo ahora** desactivado. Toque **Guardar en calendario** y confirme. En Home Assistant, abra **Calendario** y seleccione **Historial de la terapia**. Verá cada sesión en su fecha original. Su puntuación, presión y otras lecturas se mantienen privadas.

**¿Desea que las luces o las persianas respondan ahora?** En Home Assistant, abra **Ajustes → Dispositivos y servicios → OpenSnooze**. Toque el icono de engranaje junto a su dispositivo, active **Permitir la reproducción en vivo** y guarde. En OpenSnooze, verifique que ambos eventos de sesión estén activados y que la máquina esté permitida. Elija la noche, active **Ejecutar rutinas en vivo ahora**, toque **Guardar y ejecutar rutinas** y confirme. Verifique su entorno primero. Los dispositivos reales pueden moverse.

OpenSnooze verifica la sesión guardada con sus configuraciones de inicio y fin. Home Assistant ejecuta un evento de inicio y uno de fin con una diferencia de aproximadamente un segundo, incluso durante una noche con interrupciones. Home Assistant verifica la hora actual y registra nuevas acciones. La terapia activa y las sesiones previamente reproducidas pueden impedir la reproducción. Si la entrega no es segura, revise **Calendario** y la automatización **Registros** antes de intentar de nuevo. La aplicación nunca programa una reproducción para que se ejecute más tarde.

<a name="morning-shades"></a>

## Subir las persianas por la mañana

La señal es la parada del tratamiento por parte del dispositivo. Un intervalo de tiempo matutino evita que la función de pausa de la máscara a las 3:00 AM active la luz.

<img src="Images/shades.png" width="384" alt="Cuando una sesión termina entre las 6:00 AM y la 1:00 PM, abra las cortinas del dormitorio.">

1. [Conéctese una vez](#connect-once). En Home Assistant, abra **Ajustes → Automatizaciones y escenas → Crear automatizaciones → Crear nueva automatización**.
2. Bajo **Cuando**, seleccione **Añadir disparador → Por destino**. Elija la entidad **Actualización** del teléfono OpenSnooze, seleccione [Evento recibido](https://www.home-assistant.io/triggers/event.received/) y elija el tipo de evento `test`.
3. Bajo **Luego, haga lo siguiente**, agregue [Crear una notificación persistente](https://www.home-assistant.io/integrations/persistent_notification/) con el mensaje "Las persianas se abrirán ahora". Guarde la automatización.
4. Envía otro **Prueba de conexión** desde OpenSnooze. Busca el mensaje en Home Assistant. Si no está presente, [verifique el registro](#trace-a-missed-routine) antes de continuar.
5. Edite la automatización. Reemplace `test` con **solo** `session_ended`. Debajo de **Y si**, agregue un [Condición de tiempo](https://www.home-assistant.io/conditions/time/). Pruebe con **Después de las 6:00 AM** y **antes de la 1 PM**, o elija una ventana que se adapte a sus mañanas.
6. Deje la notificación activa durante una mañana para verificar el horario. Cuando funcione correctamente, reemplace esa acción con [Abrir la tapa](https://www.home-assistant.io/actions/cover.open_cover/) y seleccione **solo las persianas del dormitorio**. Guarde los cambios.

**¿Se levanta brevemente por la mañana?** En OpenSnooze, **Ajustes → Conexión y actividad → Permitir una pausa de → 5 minutos** le da tiempo para reiniciar la terapia. Este retraso también afecta a otras funciones y alertas de la sesión. Requiere una confirmación adicional de la máquina, que puede retrasarse o perderse mientras el teléfono está bloqueado. Utilice **Sin retraso** para obtener la respuesta más rápida.

<a name="bedtime-door-check"></a>

## Comprobar las puertas al acostarme

Reciba una notificación si una cerradura o puerta de garaje necesita atención, incluyendo cuando un dispositivo no puede informar de su estado. Esta rutina solo verifica y envía un mensaje. Nunca abre ni cierra una puerta ni opera una cerradura.

<img src="Images/doors.png" width="384" alt="Si la puerta del garaje está abierta cuando comienza una sesión, se enviará un recordatorio.">

1. [Conéctese una vez](#connect-once). Cree una **nueva** automatización. Bajo **Cuando**, seleccione **Añadir disparador → Por destino**. Seleccione la entidad del teléfono **Actualización**, luego **Evento recibido** y el tipo de evento `test`.
2. Bajo **Y si**, agregue **Bloqueos → No**. Dentro de **No**, seleccione **Bloqueos → And** una sola vez. Dentro de ese grupo, agregue un [Estado del dispositivo](https://www.home-assistant.io/conditions/state/) para cada dispositivo que desee verificar.
   - La puerta principal [bloquear](https://www.home-assistant.io/integrations/lock/) está **Bloqueado**.
   - El pestillo de la puerta trasera es el **Bloqueado**.
   - Cada garaje [puerta](https://www.home-assistant.io/integrations/cover/) es **Cerrado**.
   - Para verificar si una puerta está físicamente cerrada, incluya el sensor de contacto de la puerta como **Cerrado** también. Un cerrojo por sí solo indica la posición del pestillo.
3. Bajo **Luego, haga lo siguiente**, seleccione [Enviar una notificación a su teléfono](https://companion.home-assistant.io/docs/notifications/notifications-basic/) si tiene la aplicación complementaria de Home Assistant, o **Crear una notificación persistente** para un mensaje dentro de Home Assistant. Intente con el siguiente mensaje: "Por favor, revise las puertas. No se pudo confirmar el estado de una cerradura o puerta de garaje."
4. Guarde y envíe un **Prueba de conexión**. Si todos los estados coinciden, el [registro de automatización](https://www.home-assistant.io/docs/automation/testing/) debe detenerse en la condición. Para probar la alerta sin tocar una puerta, cambie temporalmente una condición de **Bloqueado** a **Desbloqueado** mientras que esa cerradura informa **Bloqueado**. Guarde, envíe otra verificación y confirme que la notificación llega.
5. Restaurar **Bloqueado** y cambiar el disparador de `test` a **solo** `session_started`. Guardar. Agregue un intervalo de tiempo para la noche si desea evitar las siestas.

**¿Por qué existen dos grupos?** [And](https://www.home-assistant.io/conditions/and/) pregunta si cada dispositivo informa el estado esperado. [No](https://www.home-assistant.io/conditions/not/) invierte esa respuesta. Un solo dispositivo desbloqueado, atascado, abierto, desconocido o no disponible es suficiente para recibir un recordatorio.

Utilice esto como un recordatorio adicional. Un evento omitido, una lectura de sensor desactualizada o una notificación retrasada pueden impedir que reciba información. El silencio no confirma que el sistema esté funcionando correctamente.

<a name="keep-home-routines-off-when-traveling"></a>

## Desactive las rutinas programadas para el hogar cuando esté de viaje

Elija la máquina que permanecerá en su dormitorio. Esta aplicación funciona con Home Assistant, MQTT, Node-RED y n8n. Aún podrá ver ambas máquinas juntas en las secciones de "Noche" e "Historial".

<img src="Images/homeOnly.png" width="384" alt="Solo las máquinas seleccionadas están activadas. Solo la opción &quot;Inicio&quot; está marcada y la opción &quot;Viaje&quot; no está marcada.">

1. Abra **Ajustes → Casa inteligente**. Toque la conexión que gestiona sus rutinas domésticas.
2. Toque **Dispositivos** y encienda **Sólo dispositivos seleccionados**.
3. Bajo **Utilice sólo un dispositivo**, toque **Solo el equipo de casa**. Si no ha asignado un nombre a su dispositivo, busque en su lugar el modelo del mismo.
4. Verifique **Sesión iniciada** para la hora de acostarse y **Sesión finalizada** para la hora de despertarse. Toque **Guardar**. Los mismos ajustes de evento también deben estar activados en la conexión. Repita el proceso para cada conexión doméstica.
5. En la sección **Casa inteligente**, abra **Simulador de automatización**. Seleccione una noche guardada de su dispositivo de viaje. Busque **Máquina excluida**. Esta vista previa no envía ningún dato. **Eventos de prueba** puede activar rutinas reales.

Las máquinas nuevas permanecen apagadas hasta que las seleccionas. Esta configuración se aplica a la máquina, por lo que si llevas la máquina del dormitorio de viaje, apágala en esta lista antes de salir. HMS-CPAP combina sus sesiones en vivo bajo una única opción. Solo un dispositivo Transcend Micro puede compartir informes guardados.

<a name="trace-a-missed-routine"></a>

## Rastrear una rutina perdida

Verifique estos puntos en orden para determinar dónde se interrumpió la señal.

<img src="Images/trace.png" width="384" alt="Busque la notificación &quot;Sesión finalizada&quot;, luego &quot;Actualización del hogar inteligente enviada&quot;, y luego verifique la automatización en Home Assistant.">

1. **¿Lo detectó OpenSnooze?** En **Ajustes → Conexión y actividad → Actividad reciente**, busque **Sesión iniciada** o **Sesión finalizada** en el momento esperado. Una desconexión de Bluetooth no se considera una interrupción. Si deslizó la aplicación OpenSnooze para cerrarla, vuelva a abrirla.
2. **¿El teléfono lo envió?** Busque **Actualización de hogar inteligente enviado**, **Esperando para volver a enviar** o **Entrega fallida**. Verifique los interruptores debajo de **Ajustes → Hogar inteligente →** su dispositivo. Un informe guardado puede llegar más tarde sin necesidad de reproducir una sesión que se perdió.
3. **¿Lo recibió Home Assistant?** Verifique la **Actualización** hora y el tipo de evento del teléfono. Envíe una **Prueba de conexión** si es necesario. Esto verifica la ruta a Home Assistant. Una rutina completada que solo escuche eventos de sesión debe ignorarla.
4. **¿Qué se ejecutó?** Abra la configuración de automatización [traza](https://www.home-assistant.io/docs/automation/testing/) para ese período de tiempo. Verifique el teléfono seleccionado, el tipo de evento, el intervalo de tiempo y cada condición. Evite ejecutar las acciones finales manualmente mientras soluciona problemas con las persianas automáticas.

[Todas las guías](README.md)

---

<p align="center">
  <a href="../../../Guides/HomeAssistant.md">English</a>&nbsp; <a href="../../bg/Guides/HomeAssistant.md">Български</a>&nbsp; <a href="../../de/Guides/HomeAssistant.md">Deutsch</a>&nbsp; <strong>Español</strong>&nbsp; <a href="../../fr/Guides/HomeAssistant.md">Français</a>&nbsp; <a href="../../it/Guides/HomeAssistant.md">Italiano</a>&nbsp; <a href="../../ja/Guides/HomeAssistant.md">日本語</a><br>
  <a href="../../ko/Guides/HomeAssistant.md">한국어</a>&nbsp; <a href="../../pt/Guides/HomeAssistant.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/HomeAssistant.md">Русский</a>&nbsp; <a href="../../fi/Guides/HomeAssistant.md">Suomi</a>&nbsp; <a href="../../uk/Guides/HomeAssistant.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/HomeAssistant.md">简体中文</a>
</p>
