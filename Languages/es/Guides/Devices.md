# Dispositivos y preferencias

[Todas las guías](README.md) · [Sincronización cercana](#sync-iphone--ipad) · [iPhone Duo](#iphone-duo) · [Apple Watch y widgets](#apple-watch-widgets-and-shortcuts) · [Apariencia](#appearance) · [Idiomas](#languages)

<a name="sync-iphone--ipad"></a>

## Sincronización iPhone y iPad

<img src="Images/sync.png" width="384" alt="En su iPhone y en su iPad, active la función &quot;Sincronización de informes cercanos&quot;.">

1. Utilice la misma cuenta de Apple en ambos dispositivos. Active "Contraseñas y Llave" en iCloud y active la conexión Wi-Fi.
2. En iPhone, abra **Ajustes → Sincronización iPhone y iPad** y active **Sincronizar informes cercanos**. Permita el acceso a la red local.
3. Abra OpenSnooze en el iPad y seleccione **Sincronización iPhone y iPad** desde la pantalla de bienvenida o desde la configuración. Active el mismo interruptor. Mantenga ambas aplicaciones abiertas y el dispositivo CPAP desbloqueado cerca hasta que ambas muestren **conectado**. El primer emparejamiento puede tardar unos minutos.
4. Después de la primera sincronización exitosa, puede activar **Prueba en el fondo** en ambos dispositivos. Mantenga activadas las funciones de Wi-Fi, Bluetooth y Actualización en segundo plano. OpenSnooze puede entonces intentar sincronizarse mientras utiliza otras aplicaciones, incluso con la función de bloqueo de aplicaciones activada. Por defecto, los dispositivos también deben estar desbloqueados.
5. Para abrir OpenSnooze en el iPad y mantener el iPhone bloqueado, active **Sincronizar mientras este iPhone está bloqueado** en el teléfono. Esto es opcional y es una configuración independiente en cada dispositivo. Después de reiniciar, desbloquee ese dispositivo una vez antes de intentar la sincronización en segundo plano.
6. Para una actualización inmediata, abra ambas aplicaciones cerca una de la otra. **Sincronizar ahora** reinicia la búsqueda. Si la conexión falla, verifique el permiso de la red local e intente usar la misma red Wi-Fi en ambos dispositivos. Cada dispositivo continúa funcionando sin conexión.

Al abrir cualquiera de las aplicaciones, se muestra brevemente un identificador Bluetooth que rota cuando la sincronización en segundo plano está habilitada. El otro dispositivo puede reconocerlo mediante una búsqueda filtrada. Bluetooth nunca transmite informes. Cada dispositivo también solicita datos [Oportunidades de actualización en segundo plano](https://developer.apple.com/documentation/backgroundtasks/choosing-background-strategies-for-your-app) y puede finalizar una transferencia en curso o intentar continuar después de un almacenamiento local. iOS controla el descubrimiento y la programación. Cuando ambas aplicaciones están en segundo plano, sus ventanas de ejecución deben superponerse para evitar retrasos en la sincronización. Después de cerrar la aplicación forzosamente, vuelva a abrirla. **Última sincronización** registra la última transferencia confirmada en este dispositivo.

Solo el iPhone genera la clave de emparejamiento aleatoria. [iCloud Keychain](https://developer.apple.com/documentation/security/ksecattrsynchronizable) comparte esa clave entre los dispositivos. OpenSnooze no almacena informes en iCloud, siguiendo las indicaciones de [Guía de revisión de aplicaciones, sección 5.1.3(ii)](https://developer.apple.com/app-store/review/guidelines/#health-and-health-research). El proceso de emparejamiento es opcional en cada dispositivo. Desactivarlo interrumpe la conexión local y deja el elemento de llavero compartido intacto. Un cambio en la clave de emparejamiento pausa la sincronización hasta que verifique la cuenta de Apple y active y desactive el interruptor.

La sincronización bloqueada mantiene una copia de la clave de emparejamiento, accesible solo desde el dispositivo, después del primer desbloqueo. Verifica esa clave con el emparejamiento original en esta instalación. Cuando la aplicación está desbloqueada, OpenSnooze siempre verifica el elemento del llavero de iCloud. Cuando la aplicación detecta una clave modificada o faltante, desactiva la sincronización bloqueada. Desactivar la sincronización bloqueada, la sincronización en segundo plano o la sincronización cercana elimina la copia local y restaura las protecciones de informe normales.

Los dispositivos se descubren mutuamente utilizando Bonjour y transfieren directamente los historiales de la máquina guardados a través de una conexión TLS autenticada. Esto incluye nombres de los dispositivos, noches, eventos registrados, lecturas, gráficos, equipos y logros. Las muestras, las credenciales de Bluetooth, los datos de Apple Health, la configuración del dispositivo, las reglas de alerta y los destinos de domótica permanecen almacenados localmente. Puede dejar el AirSense conectado a su iPhone. Una noche replicada no puede reproducir una rutina de domótica ni una alerta de sesión.

OpenSnooze compara bloques semanales, valida cada bloque modificado y guarda la biblioteca combinada de forma atómica. Los cambios durante la transferencia provocan un reintento a partir de la última copia local. Las noches completas tienen prioridad sobre las lecturas provisionales. Los dispositivos ambiguos se mantienen separados. Los bloques verificados se pueden reutilizar en caso de interrupciones de conexión mientras las aplicaciones permanecen activas, hasta 32 MB en memoria. El intercambio admite hasta 256 MB de datos de noche codificados por biblioteca y 128 MB por bloque semanal. Los historiales más extensos se pueden transferir por separado utilizando Informes y archivos.

Eliminar un dispositivo deja intacta la copia del otro dispositivo y evita que el historial eliminado se sincronice de nuevo mientras esta biblioteca exista. Borrar el último informe desactiva la sincronización cercana y elimina la lista de exclusiones. Reactivar la sincronización puede restaurar datos del otro dispositivo.

## iPhone Duo

En iOS 27.1 y versiones posteriores, las secciones "Bienvenida", "Noche", "Historial" y el calendario utilizan las áreas de plegado y cámara reportadas por SwiftUI. Abra el teléfono para mantener visibles dos páginas. Un plegado vertical coloca las páginas una al lado de la otra, mientras que un plegado horizontal las apila. Cada página se desplaza de forma independiente. En la pantalla de inicio, el mismo contenido se muestra siguiendo un único orden de lectura.

Toque una señal o la línea de tiempo para comparar los datos en el momento seleccionado. La comparación mostrará espacios donde un canal no tenga datos cercanos. Toque "Borrar" para volver al resumen. En la sección "Historial", seleccione una barra para previsualizar una noche y abrir el informe completo. El rango de tiempo, la noche seleccionada y la señal seleccionada se muestran fuera del diseño de la página, que puede variar.

<a name="apple-watch-widgets-and-shortcuts"></a>

## Apple Watch, widgets y atajos

**Ajustes → De un vistazo → Galería de widgets** Muestra una vista previa de los ocho widgets con sus resultados guardados. Elija un fondo de pantalla claro u oscuro, y el tamaño para la pantalla de inicio o la pantalla de bloqueo. Abrir la galería no modifica la opción de compartir.

**Ajustes → De un vistazo** Requiere permisos separados para cada una de las siguientes funciones.

- **Apple Watch** Utiliza WatchConnectivity para enviar los últimos 14 días del calendario de la vista seleccionada a su reloj emparejado. Visualice los detalles nocturnos y un promedio de siete días sin necesidad de abrir otra conexión CPAP. Cuando desactive la función de sincronización, revise el aviso de eliminación pendiente hasta que el reloj confirme la eliminación. También puede utilizar **Despeje este reloj → Despejar y hacer una pausa** directamente en el reloj. Esta función permanecerá en pausa hasta que la reanude.
- **Puntuación nocturna** Mantiene sus tres campos existentes. **Widgets detallados** Permite visualizar de forma rápida la duración del tratamiento, el AHI (Índice de Apnea-Hipopnea), las fugas, el estado de la mascarilla (encendida/apagada), "Mi semana", "Dos semanas" y una vista general de la noche. Los widgets detallados y la función "Watch" muestran la fecha, la duración, la puntuación, el AHI, el tipo y el valor de la fuga, el estado parcial y el número de mascarillas utilizadas. Los nombres de los dispositivos, las credenciales, las líneas de tiempo de eventos y las muestras de HealthKit están excluidos. El soporte para la pantalla de bloqueo depende del tamaño del widget.
- **Atajos** Permite acceder a un resumen autenticado o a una medición individual del día anterior. El acceso directo a la conexión abre la pantalla de estado. Los valores faltantes nunca se muestran como ceros.
- **Actividad en vivo** muestra el tiempo transcurrido desde que se detectó una sesión de AirSense. La aplicación debe estar activa para iniciarla. El fin de la sesión y la pérdida de conexión la interrumpen. El sistema puede finalizarla antes.

<a name="appearance"></a>

## Apariencia

Abra **Ajustes → Aspecto y bloqueo** para cambiar entre los modos Sistema, Claro y Oscuro. OpenSnooze, por defecto, se adapta a la configuración de su dispositivo.

**Ajustes → Aspecto y bloqueo → Lectura cómoda** Aumenta el tamaño mínimo del texto, proporciona más espacio para los controles y simplifica las etiquetas de los gráficos. Los tamaños de texto del sistema más grandes siguen siendo aplicables. En la misma página, hay interruptores separados para **Alto contraste**, **Saludo matutino**, **Animaciones de hitos** y **Vibraciones de hitos**.

<a name="languages"></a>

## Idiomas

OpenSnooze se adapta al idioma de su dispositivo. Para usar un idioma diferente en su iPhone o iPad, abra **Ajustes → Aspecto y bloqueo → Idioma** en OpenSnooze. Seleccione su idioma en la página de configuración de iOS que se abre. Si la opción no aparece, agregue primero un segundo idioma en **Ajustes → General → Idioma y Región**.

La interfaz admite los idiomas inglés, búlgaro, finlandés, francés, alemán, italiano, japonés, coreano, portugués (Brasil), ruso, chino simplificado, español y ucraniano. El inglés es el idioma predeterminado. Cambiar de idioma no afecta a sus notas, notificaciones personalizadas ni a los datos guardados. Los formatos de importación y los nombres de los eventos del hogar inteligente permanecen iguales.

[Todas las guías](README.md)

---

<p align="center">
  <a href="../../../Guides/Devices.md">English</a>&nbsp; <a href="../../bg/Guides/Devices.md">Български</a>&nbsp; <a href="../../de/Guides/Devices.md">Deutsch</a>&nbsp; <strong>Español</strong>&nbsp; <a href="../../fr/Guides/Devices.md">Français</a>&nbsp; <a href="../../it/Guides/Devices.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Devices.md">日本語</a><br>
  <a href="../../ko/Guides/Devices.md">한국어</a>&nbsp; <a href="../../pt/Guides/Devices.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Devices.md">Русский</a>&nbsp; <a href="../../fi/Guides/Devices.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Devices.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Devices.md">简体中文</a>
</p>
