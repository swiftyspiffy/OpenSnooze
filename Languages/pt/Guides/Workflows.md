# Conectar outras ferramentas

[Todos os guias](README.md) · [Node-RED](#bedtime-lamp) · [n8n](#nightly-log) · [MQTT](#mqtt-dashboard)

Cada destino possui suas próprias configurações em **Ajustes → Casa inteligente**. Comece desativando o compartilhamento automático. Selecione apenas os dados que você deseja compartilhar. Mantenha os endereços privados e utilize um receptor em que você confia. Um **Teste de conexão** testa a conexão sem enviar seu relatório. Outros eventos de teste utilizam dados simulados e ainda podem executar ações reais.

<a name="bedtime-lamp"></a>

## Luminária de cabeceira

Use este recurso se você já controla uma lâmpada com dimmer através do Node-RED. Você precisará de uma fonte de dados em tempo real, como um [AirSense 11 com Keep conectado](Machines.md#airsense-11-pairing). Não são necessárias medições noturnas.

<img src="Images/lamp.png" width="384" alt="Quando uma sessão é iniciada, ignore os eventos de teste e diminua o brilho da lâmpada para 15% durante os eventos reais.">

1. Importe o [Fluxo Node-RED](../../../Examples/Node-RED.json). Em **Choose a private path**, substitua o espaço reservado por um valor aleatório longo. Restrinja o acesso à sua rede e implante.
2. No OpenSnooze, selecione **Ajustes → Casa inteligente → Outros webhook**. Cole o endereço HTTPS completo desse caminho, nomeie-o como "Lâmpada de dormir" e toque em **Salvar conexão**.
3. Abra **Luminária de cabeceira → Eventos de teste → Teste de conexão → Enviar evento de teste**. Procure por `test` na barra lateral de depuração do Node-RED.
4. No fluxo, conecte a saída **segundo** de **Night / Start / End / Test / Connection / Live** a um nó de depuração temporário que exiba apenas `msg.payload.event_type`. Implante e envie **Eventos de teste → Sessão iniciada**. Espere por `session_started`.
5. Substitua esse nó temporário por um [Alternar nó](https://nodered.org/docs/user-guide/nodes#switch) que permita a passagem de mensagens apenas quando `msg.payload.simulated` **is null**. Eventos reais omitem este campo. Eventos de teste definem-no como `true`. Após a alteração, substitua o payload recebido pelo comando que sua lâmpada existente espera, como um brilho fixo de 15%. Um nível fixo é seguro para ser repetido caso uma mensagem chegue duas vezes.
6. Implante e repita a simulação de início. A lâmpada deve permanecer inalterada. No OpenSnooze, ative **Sessão iniciada** em **Eventos em tempo real** para este destino. Verifique a lâmpada durante sua próxima sessão real.

Se você também usa o seu aparelho para cochilos, adicione uma condição de horário noturno na configuração do fluxo da sua luminária.

<a name="nightly-log"></a>

## Registro noturno

Utilize o n8n para manter uma linha por data de relatório. Este exemplo assume uma única máquina. Relatórios de máquinas diferentes com a mesma data podem sobrescrever uns aos outros. Escolha um grupo privado [Projeto n8n](https://docs.n8n.io/data/data-tables/) cujos membros possam visualizar seus dados.

<img src="Images/nightlyLog.png" width="384" alt="Uma única entrada, datada de 21 de dezembro, mostra 6 horas e 30 minutos, que são convertidos para 6,5 horas no sistema n8n.">

1. [Configure o fluxo de trabalho n8n incluso](SmartHome.md#n8n) e verifique a conexão. Nesse projeto, crie uma tabela de dados com uma coluna de texto chamada `night` e uma coluna numérica chamada `hours`.
2. Conecte um [Filter](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.filter/) ao [saída regular](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.respondtowebhook/) de **Night saved**. Utilize uma condição booleana e exija que a seguinte expressão seja verdadeira. Isso exclui testes e casos de uso ausentes, mantendo um valor zero reportado.

   ```js
   {{ $json.body.simulated !== true && !!$json.body.date && typeof $json.body.usage_minutes === 'number' }}
   ```

3. Conecte o filtro a um [Nó da Tabela de Dados](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.datatable/rows/). Escolha **Row → Upsert** e a tabela que você criou. Faça o mapeamento de `night` com `{{ $json.body.date }}`. Mapeie `night` para o mesmo valor e `hours` para `{{ $json.body.usage_minutes / 60 }}`. Publique o fluxo de trabalho.
4. No destino do OpenSnooze salvo, envie **Eventos de teste → Noite completa**. A tabela deve permanecer vazia. Em seguida, em **Resultados noturnos**, selecione apenas **Tempo de uso**. Toque em **Revisar e enviar a noite mais recente**, verifique a data e o destino, e envie um relatório completo quando estiver pronto.
5. Verifique a tabela para a data e os horários. Enviar o mesmo relatório novamente deve atualizar a mesma linha. Se você deseja que isso aconteça automaticamente, ative a opção **Enviar após cada salvamento**.

Uma noite parcial pode ser alterada no próximo salvamento. Para registrar apenas relatórios completos, adicione `&& $json.body.partial === false` à expressão do filtro. Verifique a tabela em si, pois o fluxo de trabalho responde antes de gravar a linha.

<a name="mqtt-dashboard"></a>

## Painel MQTT

Use isto se o seu painel puder ler dados JSON de um broker MQTT.

<img src="Images/mqtt.png" width="384" alt="Selecione o tempo de uso, revise e envie os dados da última noite, e então verifique a mesma duração no painel de controle.">

1. Em **Ajustes → Casa inteligente → MQTT**, insira o endereço do seu corretor e uma conta dedicada, e então toque em **Salvar conexão**. Utilize a porta TLS do corretor com `mqtts://`.
2. Abra o destino salvo e expanda **MQTT Detalhes**. Copie o tópico que termina em `/#`. Conceda à aplicação a permissão para publicar nesse canal e conceda ao seu painel a permissão para lê-lo.
3. Inicie primeiro o cliente do painel. Envie **Eventos de teste → Teste de conexão** e procure por `test` no tópico que termina em `/test`. O broker não armazena essas mensagens para clientes subsequentes.
4. Para o seu painel, substitua o último "`/#`" por "`/night`". Exiba as flags "`date`", "`usage_minutes`" e "`partial`" do relatório. Ignore as mensagens em que "`simulated`" é verdadeiro. Mostre um traço ("-") se uma leitura estiver ausente.
5. No OpenSnooze, selecione **Tempo de uso**, limpe os campos indesejados e toque em **Revisar e enviar a noite mais recente**. Verifique a data e o valor no painel antes de ativar **Enviar após cada salvamento**.

Para uma rotina personalizada, assine `/session` e ative as duas opções de alternância de sessões. Consulte [campos de mensagem](SmartHome.md#message-format) e [Descoberta via MQTT](SmartHome.md#mqtt-and-home-assistant-discovery) para mais opções.

[Todos os guias](README.md)

---

<p align="center">
  <a href="../../../Guides/Workflows.md">English</a>&nbsp; <a href="../../bg/Guides/Workflows.md">Български</a>&nbsp; <a href="../../de/Guides/Workflows.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Workflows.md">Español</a>&nbsp; <a href="../../fr/Guides/Workflows.md">Français</a>&nbsp; <a href="../../it/Guides/Workflows.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Workflows.md">日本語</a><br>
  <a href="../../ko/Guides/Workflows.md">한국어</a>&nbsp; <strong>Português&nbsp;(Brasil)</strong>&nbsp; <a href="../../ru/Guides/Workflows.md">Русский</a>&nbsp; <a href="../../fi/Guides/Workflows.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Workflows.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Workflows.md">简体中文</a>
</p>
