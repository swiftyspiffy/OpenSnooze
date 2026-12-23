# Rotinas do Home Assistant

[Todos os guias](README.md) · [Abrir as persianas de manhã](#morning-shades) · [Verificar as portas ao deitar](#bedtime-door-check) · [Viagem](#keep-home-routines-off-when-traveling) · [Solução de problemas](#trace-a-missed-routine)

Estes exemplos utilizam o **OpenSnooze integração** no Home Assistant. Seu telefone se comunica com o seu AirSense 11 e informa ao Home Assistant quando a terapia começa ou termina. Você pode manter os resultados noturnos e as medições em tempo real privados. Para uma automação de webhook existente, consulte [Webhooks do Home Assistant](SmartHome.md#home-assistant-webhooks).

<a name="connect-once"></a>

## Conecte-se apenas uma vez

Verifique se o link de pareamento começa com `https://`. Para um link HTTP mais antigo, consulte [Endereço seguro](#secure-address).

Se o seu telefone já aparece em **OpenSnooze** no Home Assistant e você já tem um destino salvo no aplicativo, ignore os passos 2 e 3.

1. No seu celular, [Emparelhe seu dispositivo AirSense 11](Machines.md#airsense-11-pairing) e ligue **Manter conexão**. Abra **Ajustes → Conexão e atividade** e procure por **Escutando mudanças na sessão** antes de dormir.
2. No Home Assistant, [instale a integração](https://github.com/swiftyspiffy/hass-opensnooze#install), se necessário. Abra **Ajustes → Dispositivos e serviços → Adicionar integração → OpenSnooze**. Você já adicionou seu telefone? Selecione o ícone de engrenagem ao lado dele e, em seguida, **Mostrar código de pareamento**.
3. No OpenSnooze, abra **Ajustes → Casa inteligente → Home Assistant → Código de digitalização QR**. Digitalize o código que aparece em outra tela ou cole o endereço. Mantenha essa informação em sigilo. Verifique o endereço, toque em **Salvar conexão** e finalize a configuração no Home Assistant.
4. Abra o destino salvo no aplicativo OpenSnooze. Em **Eventos em tempo real**, ative **Sessão iniciada** e **Sessão encerrada**. Deixe a função de sessão do telefone **Notificações** desativada se você não quiser um alerta separado.
5. Se as rotinas existentes responderem aos testes, utilize uma entrada e um destino OpenSnooze separados para praticar. Escolha **Eventos de teste → Teste de conexão → Enviar evento de teste**. No Home Assistant, verifique a entrada do dispositivo OpenSnooze **Atualização**. Verifique se há um novo carimbo de data/hora e o tipo de evento `test`. O indicador **Conexão** monitora o Bluetooth separadamente.

**Teste com uma mensagem primeiro.** Uma sessão simulada pode executar rotinas reais. Ambos os guias abaixo começam com a verificação de conexão e uma notificação.

<a name="secure-address"></a>

## Endereço seguro

Se uma conexão exibir a mensagem "**Pausado**", suas configurações não serão atualizadas até que você salve um endereço seguro.

1. Verifique o código de pareamento no Home Assistant. Utilize um endereço HTTPS para o mesmo servidor Home Assistant, acessível a partir do seu telefone com um certificado confiável. Um endereço HTTP local pode aparecer se o Home Assistant não tiver uma URL interna segura configurada.
2. Peça à pessoa que gerencia seu servidor o endereço seguro. Não basta apenas alterar as letras no link antigo. Mantenha o caminho privado original `/api/webhook/…` e nunca compartilhe o código com outro site.
3. Em **Ajustes → Casa inteligente**, escolha o destino e **Editar nome ou endereço**. Cole o link seguro completo, verifique o host e salve. Alterar o endereço limpa as mensagens na fila e altera os identificadores da máquina. Verifique qualquer rotina que seja direcionada a uma única máquina.
4. Desative as ações reais antes de usar **Eventos de teste → Teste de conexão**. Verifique o recebimento no Home Assistant e, em seguida, reative apenas as rotinas que você deseja.

<a name="when-home-assistant-opens-but-updates-are-missing"></a>

## Quando o Home Assistant é aberto, mas as atualizações estão faltando

Se o OpenSnooze mostrar **Entrega não confirmada**, o Home Assistant respondeu, mas não indicou se recebeu o evento. Verifique a hora **Atualização** do seu telefone no Home Assistant antes de tentar novamente. Se você criou a automação do webhook manualmente, verifique o registro dela em vez disso. É possível que ela já tenha sido executada.

**Usando Tailscale?** Mantenha o endereço HTTPS atual. No seu iPhone ou iPad, você pode conectar utilizando um código de seis dígitos.

1. No Home Assistant, abra **Ajustes → Dispositivos e serviços → OpenSnooze**. Toque no ícone de engrenagem ao lado do seu dispositivo. Escolha **Permitir dispositivos Tailscale → Emparelhe com uma verificação de conexão**. Mantenha essa página aberta.
2. Em três minutos, abra o destino salvo no aplicativo OpenSnooze. Toque em **Eventos de teste → Teste de conexão → Enviar evento de teste**.
3. Insira os seis dígitos do OpenSnooze no Home Assistant, e então escolha **Aprovar dispositivo**. Envie uma segunda verificação e procure por **Atualização** com o tipo de evento `test`.

Se o seu aplicativo não exibir um código, [Escolha o dispositivo pelo nome ou insira o endereço](https://github.com/swiftyspiffy/hass-opensnooze#using-tailscale). O Home Assistant precisa visualizar o endereço próprio do dispositivo. **Revisar ou remover dispositivos aprovados** permite que você interrompa o acesso via Tailscale para um dispositivo perdido ou substituído.

**Está utilizando o Home Assistant Link?** Se você possui uma assinatura, pode enviar eventos através do Nabu Casa. No menu de configurações, escolha **Home Assistant Cloud (Link)**, ative-o e salve. Abra as configurações novamente e escolha **Mostrar código de pareamento com a nuvem**. Digitalize esse código privado no aplicativo OpenSnooze e salve. Faça um teste de conexão. Desative o acesso à nuvem no mesmo menu para desativar o endereço. A opção de rede doméstica permanece disponível.

Essas opções exigem a versão 0.3.0 ou superior da integração OpenSnooze.

<a name="recover-a-missed-night"></a>

## Recuperar uma noite de uso perdida

Utilize um destino compatível com a versão 0.4.0 ou superior do [OpenSnooze integração](https://github.com/swiftyspiffy/hass-opensnooze). Um webhook de automação direta pode executar ações em qualquer mensagem.

1. Abra **Ajustes → Casa inteligente**, selecione o seu destino Home Assistant e toque em **Reproduzir a noite anterior**.
2. Verifique a máquina, a data e os horários de início e fim registrados. Toque em **Noite registrada** para selecionar outra data. Apenas os relatórios salvos com intervalos completos estão disponíveis.
3. Desligue **Executar rotinas agora**. Toque **Salvar no calendário** e confirme. No Home Assistant, abra **Calendário** e selecione **Histórico do tratamento**. Você verá cada sessão na sua data original. Sua pontuação, pressão e outras informações permanecem privadas.

**Deseja que as luzes ou as persianas respondam imediatamente?** No Home Assistant, abra **Ajustes → Dispositivos e serviços → OpenSnooze**. Toque no ícone de engrenagem ao lado do seu dispositivo, ative **Permitir a reprodução em tempo real** e salve. No OpenSnooze, verifique se ambos os eventos da sessão estão ativados e se a máquina está permitida. Escolha a noite, ative **Executar rotinas agora**, toque em **Salvar e executar rotinas** e confirme. Verifique o ambiente ao seu redor primeiro. Dispositivos reais podem se mover.

O OpenSnooze verifica a sessão salva em relação às suas configurações de compartilhamento e despertar. O Home Assistant executa um evento de início e um de término com uma diferença de aproximadamente um segundo, mesmo para uma noite com interrupções. O Home Assistant verifica a hora atual e registra novas ações. A terapia ativa e as sessões previamente reproduzidas podem impedir a reprodução. Se a entrega não for confirmada, verifique **Calendário** e a automação **Rastreamentos** antes de tentar novamente. O aplicativo nunca coloca uma reprodução na fila para ser executada posteriormente.

<a name="morning-shades"></a>

## Abrir as persianas de manhã

O gatilho é a parada do tratamento pela máquina. Um intervalo de tempo matinal impede que a função de pausa da máscara, programada para as 3h da manhã, abra as persianas.

<img src="Images/shades.png" width="384" alt="Quando uma sessão termina entre as 6h e as 13h, abra as cortinas do quarto.">

1. [Conecte-se apenas uma vez](#connect-once). No Home Assistant, abra **Ajustes → Automações e cenas → Criar automação → Criar nova automação**.
2. Em **Quando**, selecione **Adicionar gatilho → Por destino**. Escolha a entidade **Atualização** do telefone OpenSnooze, selecione [Evento recebido](https://www.home-assistant.io/triggers/event.received/) e escolha o tipo de evento `test`.
3. Em **Em seguida, faça o seguinte**, adicione [Criar notificação persistente](https://www.home-assistant.io/integrations/persistent_notification/) com a mensagem "As persianas se abrirão agora." Salve a automação.
4. Envie outro **Teste de conexão** do OpenSnooze. Procure a mensagem no Home Assistant. Se ela estiver ausente, [verifique o registro](#trace-a-missed-routine) antes de continuar.
5. Edite a automação. Substitua `test` por **somente** `session_ended`. Em **E se**, adicione um [Condição de tempo](https://www.home-assistant.io/conditions/time/). Experimente **Após as 6h da manhã** e **Antes das 13h**, ou escolha uma janela que se adapte às suas manhãs.
6. Mantenha a notificação ativa durante a manhã para verificar o tempo. Quando funcionar, substitua essa ação por "[Abra a tampa](https://www.home-assistant.io/actions/cover.open_cover/)" e selecione "**apenas as cortinas do quarto**". Salve.

**Acordando brevemente pela manhã?** No OpenSnooze, **Ajustes → Conexão e atividade → Permitir uma pausa de → 5 minutos** oferece um tempo para reiniciar a terapia. Esse atraso afeta outras rotinas e alertas da sessão. É necessário uma confirmação adicional da máquina, que pode ser atrasada ou perdida enquanto o telefone está bloqueado. Utilize **Sem atraso** para obter a resposta mais rápida.

<a name="bedtime-door-check"></a>

## Verificar as portas ao deitar

Receba um lembrete caso uma fechadura ou porta de garagem precise de atenção, incluindo quando um dispositivo não consegue reportar seu status. Esta rotina apenas verifica e envia uma mensagem. Ela nunca abre ou fecha uma porta, nem opera uma fechadura.

<img src="Images/doors.png" width="384" alt="Se a porta da garagem estiver aberta quando uma sessão começar, envie um lembrete.">

1. [Conecte-se apenas uma vez](#connect-once). Crie uma **nova** automação. Em **Quando**, escolha **Adicionar gatilho → Por destino**. Selecione a entidade "**Atualização**" do telefone, em seguida, **Evento recebido** e o tipo de evento `test`.
2. Em **E se**, adicione **Bloqueios → Não**. Dentro de **Não**, selecione **Bloqueios → E** uma única vez. Dentro desse grupo, adicione um [Estado do equipamento](https://www.home-assistant.io/conditions/state/) para cada dispositivo que você deseja verificar.
   - A porta frontal [bloquear](https://www.home-assistant.io/integrations/lock/) está **Bloqueado**.
   - A trava da porta traseira é **Bloqueado**.
   - Cada compartimento [porta](https://www.home-assistant.io/integrations/cover/) tem **Fechado**.
   - Para verificar se uma porta está fisicamente fechada, inclua o sensor de contato da porta como **Fechado** também. Uma fechadura, por si só, informa a posição do trinco.
3. Em **Em seguida, faça o seguinte**, escolha [Enviar uma notificação para o seu telefone](https://companion.home-assistant.io/docs/notifications/notifications-basic/) se você tiver o aplicativo complementar Home Assistant, ou **Criar notificação persistente** para uma mensagem dentro do Home Assistant. Experimente a seguinte mensagem: "Por favor, verifique as portas. Não foi possível confirmar o status de uma fechadura ou porta de garagem."
4. Salve e envie um **Teste de conexão**. Se todos os estados corresponderem, o [rastreamento de automação](https://www.home-assistant.io/docs/automation/testing/) deve parar na condição. Para testar o alerta sem tocar em uma porta, altere temporariamente uma condição de **Bloqueado** para **Desbloqueado** enquanto essa fechadura reporta **Bloqueado**. Salve, envie outro teste e confirme se a notificação chega.
5. Restaurar **Bloqueado** e alterar o gatilho de `test` para **somente** `session_started`. Salvar. Adicione um intervalo de tempo noturno, se desejar evitar sonecas.

**Por que existem dois grupos?** [E](https://www.home-assistant.io/conditions/and/) pergunta se cada dispositivo está reportando o estado esperado. [Não](https://www.home-assistant.io/conditions/not/) inverte essa resposta. Um único dispositivo desbloqueado, travado, aberto, desconhecido ou indisponível é suficiente para gerar um lembrete.

Use isto como um lembrete adicional. Um evento não registrado, uma leitura de sensor desatualizada ou uma notificação atrasada podem impedir que você receba informações importantes. O silêncio não garante que tudo esteja seguro.

<a name="keep-home-routines-off-when-traveling"></a>

## Desative as rotinas domésticas quando estiver viajando

Escolha o aparelho que ficará no seu quarto. Este funciona com Home Assistant, MQTT, Node-RED e n8n. Você ainda pode visualizar ambos os aparelhos juntos nas seções "Noite" e "Histórico".

<img src="Images/homeOnly.png" width="384" alt="Apenas as máquinas selecionadas estão ativas. A opção &quot;Início&quot; está marcada e a opção &quot;Viagem&quot; está desmarcada.">

1. Abra **Ajustes → Casa inteligente**. Toque na conexão que executa suas rotinas domésticas.
2. Toque em **Aparelhos** e ligue **Apenas dispositivos selecionados**.
3. Em **Use apenas um dispositivo**, toque em **Só o aparelho de casa**. Se você ainda não nomeou seu aparelho, procure pelo seu modelo.
4. Verifique **Sessão iniciada** para o horário de dormir e **Sessão encerrada** para o horário de despertar. Toque em **Salvar**. As mesmas configurações de evento devem estar ativadas na conexão. Repita o processo para cada conexão doméstica.
5. Volte para **Casa inteligente** e abra **Simulador de automação**. Selecione uma noite salva do seu equipamento de viagem. Procure por **Máquinas excluídas**. Esta visualização não envia nenhum dado. **Eventos de teste** pode iniciar rotinas reais.

Novos aparelhos permanecem desligados até que você os selecione. Essa configuração acompanha o aparelho, então, se você levar o aparelho do quarto em uma viagem, desligue-o nesta lista antes de sair. O HMS-CPAP combina suas sessões ao vivo em uma única opção. Apenas o Transcend Micro pode compartilhar relatórios salvos.

<a name="trace-a-missed-routine"></a>

## Rastrear uma rotina perdida

Verifique estes itens para identificar onde o sinal foi interrompido.

<img src="Images/trace.png" width="384" alt="Procure por &quot;Sessão encerrada&quot;, depois &quot;Atualização do sistema doméstico enviada&quot;. Em seguida, verifique a automação no Home Assistant.">

1. **O OpenSnooze detectou isso?** Em **Ajustes → Conexão e atividade → Atividade recente**, procure por **Sessão iniciada** ou **Sessão encerrada** no horário esperado. Uma desconexão Bluetooth não é considerada uma interrupção. Reabra o OpenSnooze se você o tiver fechado deslizando-o para fora da tela.
2. **O telefone enviou isso?** Procure por **Smart Home atualização enviada**, **Esperando para reenviar** ou **Entrega falhada**. Verifique os interruptores localizados em **Ajustes → Casa inteligente →**, próximo ao seu destino. Um relatório salvo pode ser recebido posteriormente, sem a necessidade de repetir uma sessão que foi perdida.
3. **O Home Assistant recebeu a informação?** Verifique a **Atualização** hora e o tipo de evento no telefone. Envie um **Teste de conexão** se necessário. Isso verifica o caminho para o Home Assistant. Uma rotina finalizada que escuta apenas eventos de sessão deve ignorá-lo.
4. **O que foi executado?** Abra as [rastreamento](https://www.home-assistant.io/docs/automation/testing/) de automação para aquele período. Verifique o telefone selecionado, o tipo de evento, a janela de tempo e cada condição. Evite executar as ações finais manualmente enquanto estiver solucionando problemas com as persianas automáticas.

[Todos os guias](README.md)

---

<p align="center">
  <a href="../../../Guides/HomeAssistant.md">English</a>&nbsp; <a href="../../bg/Guides/HomeAssistant.md">Български</a>&nbsp; <a href="../../de/Guides/HomeAssistant.md">Deutsch</a>&nbsp; <a href="../../es/Guides/HomeAssistant.md">Español</a>&nbsp; <a href="../../fr/Guides/HomeAssistant.md">Français</a>&nbsp; <a href="../../it/Guides/HomeAssistant.md">Italiano</a>&nbsp; <a href="../../ja/Guides/HomeAssistant.md">日本語</a><br>
  <a href="../../ko/Guides/HomeAssistant.md">한국어</a>&nbsp; <strong>Português&nbsp;(Brasil)</strong>&nbsp; <a href="../../ru/Guides/HomeAssistant.md">Русский</a>&nbsp; <a href="../../fi/Guides/HomeAssistant.md">Suomi</a>&nbsp; <a href="../../uk/Guides/HomeAssistant.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/HomeAssistant.md">简体中文</a>
</p>
