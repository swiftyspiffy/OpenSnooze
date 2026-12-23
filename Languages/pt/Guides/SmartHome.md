# Conexões com a casa inteligente

[Todos os guias](README.md) · [Home Assistant](#local-home-assistant-integration) · [MQTT](#mqtt-and-home-assistant-discovery) · [Webhooks](#other-webhooks) · [Eventos de teste](#test-events) · [Formato da mensagem](#message-format)

<a name="set-up-a-destination"></a>

## Configure um destino

> [!IMPORTANT]
> **Utilizando o Tailscale com o Home Assistant?** O aplicativo Home Assistant pode funcionar mesmo quando as atualizações do OpenSnooze estão bloqueadas. Abra **Ajustes → Dispositivos e serviços → OpenSnooze → engrenagem ao lado do dispositivo → Permitir dispositivos Tailscale**. Escolha **Emparelhe com uma verificação de conexão** para aprovar seu iPhone ou iPad sem precisar verificar seu endereço IP. [Siga os passos](HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing).

**Reinstalando?** Uma instalação limpa interrompe o envio automático e o monitoramento do AirSense, mesmo que o pareamento ou os destinos permaneçam na sua conta. Revise cada destino e ative os eventos que você deseja. Uma atualização normal preserva suas configurações.

**Você está atualizando de uma conexão HTTP local?** [Atualizar o destino](HomeAssistant.md#secure-address) Antes de confiar nas suas rotinas matinais ou noturnas. Agora, todos os webhooks exigem HTTPS, e os brokers exigem MQTTS.

Na tela de boas-vindas, escolha **Ajustes → Casa inteligente** ou **Ajuda e comentários → Casa inteligente**. Adicione quantos destinos forem necessários. Selecione cada um para escolher seus próprios eventos e leituras. Use **Editar nome ou endereço** para renomeá-lo ou substituir o receptor. Renomear preserva as atualizações pendentes. Alterar o endereço ou as credenciais limpa as atualizações pendentes e mantém suas configurações de compartilhamento. Alterar um broker MQTT requer inserir suas credenciais novamente. Comece com **Home Assistant** para uma rotina, **MQTT** para os sensores do painel ou **Outros webhook** para um receptor JSON. Não é necessário nenhum novo pareamento Bluetooth ou integração personalizada.

1. Salve o destino. Todas as transmissões automáticas estão desativadas por padrão. **Eventos de teste → Teste de conexão** envia um teste simples sem leituras. Revise as ações de recebimento primeiro.
2. Selecione o uso, o índice de apneia-hipopneia (IAH), o vazamento, a pontuação ou o número de máscaras. **Revisar e enviar a noite mais recente** mostra o destino e as leituras antes de enviar. A biblioteca de amostras permanece no dispositivo.
3. Opcionalmente, habilite **Enviar após cada salvamento**. Você pode pular envios manuais individuais durante a revisão da importação. O AirSense automático salva os envios sem solicitar confirmação. Isso publica a data de relatório mais recente, juntamente com os dados no relatório salvo, incluindo ao salvar uma importação manual de histórico mais antigo. Ele ignora um dia provisório vazio e não envia nada se todas as leituras selecionadas estiverem ausentes. O resultado automático mais recente e idêntico é suprimido. Um resultado alterado pode ser enviado novamente.
4. **Sessão iniciada** e **Sessão encerrada** funcionam independentemente das configurações de notificação. Eles exigem monitoramento em tempo real no AirSense 11 ou HMS-CPAP. A primeira observação: uma desconexão e uma reconexão não acionam eventos. Um iPhone que está offline ou suspenso pode perder uma alteração. As tentativas automáticas de resultados são realizadas por até 24 horas, e os eventos da sessão são mantidos por 90 segundos. Novas alterações na sessão substituem as antigas. A entrega depende da concessão de tempo de execução pelo sistema iOS. Utilize esses eventos apenas para rotinas de conveniência.

## Dispositivos, filtros de despertar e histórico de entregas

- [Selecione apenas o seu equipamento para uso doméstico](HomeAssistant.md#keep-home-routines-off-when-traveling) abaixo de **Casa inteligente → Destino → Aparelhos**. É possível permitir o início e a interrupção separadamente. Ative cada evento no destino e, em seguida, escolha quais dispositivos podem enviá-lo. Com o filtro ativado, uma visualização combinada não pode ser enviada manualmente. Salve um primeiro relatório para que um dispositivo importado possa ser selecionado. As sessões ao vivo do HMS têm uma única fonte separada.
- Os destinos existentes omitem os IDs das máquinas até que você escolha habilitá-los. As fontes selecionadas enviam um identificador aleatório específico para cada destino `machine_id` e um `machine_type`. O [Integração com o Home Assistant](https://github.com/swiftyspiffy/hass-opensnooze) pode criar dispositivos separados a partir de eventos reais. Os tópicos MQTT permanecem inalterados. Os receptores podem ramificar com base nesses campos. Editar um endereço altera os IDs. Alterar as opções de compartilhamento limpa as entregas pendentes para aquele destino.
- **Filtro de despertar** Opcionalmente, limita **Sessão encerrada** a uma janela de tempo local e a uma duração de sessão observada. Utilize um receptor dedicado para rotinas matinais se outro receptor precisar de cada parada. Filtrar uma parada pode deixar um sensor de início/parada emparelhado ativo. Você pode aplicar um filtro semelhante de forma independente a um alerta de fim de sessão ou a um resumo atrasado.
- **Permitir uma pausa de** Aplica-se a todos os alertas e destinos. Retomar a contagem do tempo cancela a parada pendente. Uma parada confirmada utiliza o horário original da parada para o período de despertar. Um atraso requer uma nova leitura e pode ser perdido durante a suspensão. Deixe definido como **Sem atraso** para eventos imediatos.
- **Casa inteligente → Simulador de automação** Apresenta uma prévia do que o OpenSnooze enviaria para uma noite salva, utilizando suas configurações atuais. Nenhum evento é enviado. Assume-se um monitoramento ininterrupto e um salvamento após a terapia. O Home Assistant e outros receptores aplicam suas próprias regras separadamente.
- **Casa inteligente → Histórico de automação** mostra as alterações recentes nas sessões, as transmissões ignoradas, as tentativas, as repetições e os resultados. Filtre por destino para solucionar problemas. Um recibo confirma a entrega. Verifique o registro do destinatário para verificar a ação real.

<a name="test-events"></a>

## Eventos de teste

Abra um destino salvo, toque em **Eventos de teste**, em seguida, escolha um exemplo e revise seu destino e suas leituras. Toque em **Enviar evento de teste** para enviar uma única vez. Experimente um teste de conexão, conecte ou desconecte, inicie ou finalize uma sessão, envie uma captura instantânea em tempo real ou envie uma noite parcial, uma noite completa ou uma noite com vazamento total. Os exemplos de noite usam a data de ontem. Os exemplos usam leituras fictícias, mesmo quando o compartilhamento está desativado. Eles nunca leem seus relatórios, salvam uma noite, alteram suas configurações ou entram na fila offline.

**Os testes podem acionar ações reais e sobrescrever os valores dos sensores.** Utilize um destino de teste separado se você deseja proteger o histórico existente. A mensagem utiliza o nome do evento padrão e o tópico MQTT, com `simulated: true` e um novo ID de evento. As automações via webhook podem filtrar com base nessa flag. A integração atual com o Home Assistant trata exemplos como eventos reais. Experimente usar o dispositivo por uma parte da noite antes de usá-lo durante a noite inteira, pois o Home Assistant ignora noites mais antigas e não processa atualizações parciais para datas completas. Verifique os sensores ou o registro de automações do receptor para confirmar o que foi executado.

<a name="home-assistant-webhooks"></a>

## Webhooks do Home Assistant

Crie uma automação com um [Webhook trigger](https://www.home-assistant.io/triggers/webhook/), mantenha o acesso POST e local habilitado, e então cole a URL HTTPS completa dela no OpenSnooze. Cada ID de webhook pertence a uma única automação. Use `trigger.json.event_type` para escolher as ações. Verifique o histórico da automação após o teste. As automações diretas podem retornar o código HTTP 200 mesmo quando estão em execução, assim como o Home Assistant envia para um webhook bloqueado ou desconhecido. O OpenSnooze exibe **Entrega não confirmada** e não tentará novamente essa resposta automaticamente.

Para um receptor pré-configurado, utilize [HomeAssistant.yaml](../../../Examples/HomeAssistant.yaml) em **Editar em YAML** em uma nova automação. Substitua o espaço reservado por um ID privado, gerado aleatoriamente, antes de salvar. Um teste cria uma notificação do Home Assistant. Outras mensagens acionam o evento local `opensnooze_data`. Em uma segunda automação, utilize um gatilho de evento para `opensnooze_data` com dados do evento `{"type":"session_started"}`, por exemplo, para diminuir o brilho de uma luz. Os resultados noturnos estão disponíveis em `trigger.event.data.result`.

<a name="local-home-assistant-integration"></a>

## Integração local com o Home Assistant

O [OpenSnooze integração](https://github.com/swiftyspiffy/hass-opensnooze) cria um webhook local, além de entidades de dispositivo, evento, sensores binários de terapia e conectividade, leituras em tempo real e sensores noturnos. Não é necessário um segundo link Bluetooth.

**Você perdeu uma noite de uso?** Com a integração 0.4.0 ou posterior, selecione **Reproduzir a noite anterior** no seu destino salvo. [Salve as sessões gravadas no Calendário ou execute as rotinas em tempo real agora mesmo](HomeAssistant.md#recover-a-missed-night). A reprodução de eventos ao vivo está desativada por padrão. Se você a ativar, deverá confirmar a reprodução.

A integração confirma as atualizações aceitas com o código HTTP 204. Se você vir **Entrega não confirmada** ou [Verifique a conexão, as opções Tailscale e Home Assistant Link](HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing) antes de enviar novamente.

Se esta é a primeira vez que você está conectando, [instale a integração](https://github.com/swiftyspiffy/hass-opensnooze#install) configure o Home Assistant primeiro.

1. No Home Assistant, abra **Ajustes → Dispositivos e serviços → OpenSnooze**. Selecione a engrenagem ao lado do seu iPhone ou iPad, e então **Mostrar código de pareamento**. O código também é exibido durante a configuração inicial. A integração 0.3.0 adiciona opções opcionais de **Permitir dispositivos Tailscale** e **Home Assistant Cloud (Link)** nesse menu.
2. No OpenSnooze, abra **Ajustes → Casa inteligente → Home Assistant → Código de digitalização QR**. Aponte a câmera para o código que aparece em outra tela. Se você estiver configurando em um único dispositivo, copie e cole o endereço em vez disso. A leitura do código é feita no próprio dispositivo. Ele preenche apenas o endereço privado.
3. Verifique o destino e, em seguida, toque em **Salvar conexão**. Finalize a configuração no Home Assistant antes de enviar um teste. Ative ambas as opções de troca de sessão para o estado da terapia. As alterações de conexão e as leituras em tempo real possuem chaves independentes.

A fila offline armazena até 64 atualizações automáticas por destino em um arquivo de backup que não é incluído, e que está disponível após a primeira ativação. Cada nova tentativa mantém seu ID de evento. O compartilhamento de conexão envia o último link conhecido quando ativado e o atualiza com base em novas observações ou após quatro horas de conexão contínua. As tentativas de atualização de conexão são realizadas por até 90 segundos, independentemente de alterações na sessão. Apenas o estado mais recente do link é retentado. Um novo processo aguarda uma nova observação Bluetooth. As transmissões manuais, os instantâneos, os testes e a configuração do sensor são tentativas únicas. Alterar as opções de compartilhamento de um destino ou esquecê-lo limpa sua fila. Um receptor pode processar um pedido mesmo que a resposta seja perdida, portanto, deduplique com base no ID do evento antes de iniciar ações.

<a name="mqtt-and-home-assistant-discovery"></a>

## Descoberta via MQTT e Home Assistant

Conecte-se a um servidor (broker) criptografado, como o `mqtts://broker.example.com:8883`. Confirme a porta TLS com o operador do servidor. Utilize uma conta dedicada. **MQTT Detalhes** mostra o tópico aleatório atribuído a esta conexão. Conceda à conta apenas permissão de publicação para esses tópicos e, se necessário, para o tópico de descoberta.

Para o Home Assistant, conecte o [Integração com MQTT](https://www.home-assistant.io/integrations/mqtt/) ao mesmo broker, com a descoberta habilitada no prefixo padrão. Selecione **Adicionar ou atualizar sensores** uma vez, aguarde o dispositivo OpenSnooze aparecer e, em seguida, envie um comando "night". Oito sensores fornecem informações sobre a data do relatório, status parcial, uso, AHI (Índice de Apneia-Hipopneia), vazamento, vazamento total, pontuação e número de máscaras. Atualize a descoberta após alterar as configurações de uso ou compartilhamento de conexão para adicionar os sensores correspondentes. Um componente [entidade de evento](https://www.home-assistant.io/integrations/event.mqtt/) separado expõe as alterações de sessão. Leituras ausentes se tornam "desconhecidas". Os sensores expiram após 48 horas sem uma atualização.

- Os resultados utilizam `opensnooze/<channel>/night`, as alterações nas sessões utilizam `opensnooze/<channel>/session`, os instantâneos em tempo real utilizam o sufixo "live", as alterações na conexão utilizam o sufixo "connection" e as verificações de conexão utilizam `opensnooze/<channel>/test`. As mensagens utilizam a Qualidade de Serviço (QoS) 1 sem retenção. Os assinantes devem estar online. As automações devem tolerar entregas duplicadas.
- Apenas a descrição do dispositivo em `homeassistant/device/opensnooze_<channel>/config` é mantida. Selecione **Remover sensores** antes de excluir, caso deseje remover essa configuração. Isso não apaga o histórico registrado pelos usuários.

<a name="other-webhooks"></a>

## Outros webhooks

Utilize um endpoint HTTPS JSON POST privado que responda com o código HTTP 2xx. Para [Node-RED](https://cookbook.nodered.org/http/post-json-data-to-a-flow), importe [Node-RED.json](../../../Examples/Node-RED.json), substitua o caminho do espaço reservado por um valor aleatório longo, restrinja o acesso à rede e, em seguida, implante. As saídas do dispositivo estão dispostas na seguinte ordem: noite, início, fim, teste, conexão e ativa. Apenas a saída de teste possui um nó de depuração, que exibe apenas o nome do evento.

### n8n

1. Importe [n8n.json](../../../Examples/n8n.json). Abra **Receba o OpenSnooze**, substitua o espaço reservado no caminho por um valor aleatório longo e restrinja o acesso a clientes confiáveis. Qualquer pessoa que conheça um URL de webhook acessível pode acioná-lo.
2. Publique o fluxo de trabalho. Copie o endereço HTTPS [URL de produção](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.webhook/) e cole em **Ajustes → Casa inteligente → Outros webhook**. Salve e selecione **Eventos de teste → Teste de conexão**.
3. Conecte suas ações após **Night saved**, **Sessão iniciada**, **Sessão encerrada**, **Conexão alterada** ou **Leituras em tempo real**. Deixe **Teste recebido** separado. Leia valores como `$json.body.usage_minutes` da entrada e verifique se cada campo opcional existe. Uma resposta bem-sucedida confirma apenas o roteamento.

O fluxo de trabalho aceita os seis tipos de eventos da versão 1 e retorna o código HTTP 400 para eventos ou versões desconhecidos. Ele desativa o salvamento do histórico de execução, mas o n8n ainda pode armazenar temporariamente os corpos das requisições antes de [excluindo dados de uso](https://docs.n8n.io/hosting/scaling/execution-data/). Revise as configurações de retenção, backups e acesso antes de enviar dados de saúde.

<a name="message-format"></a>

## Formato da mensagem

Ambos os sistemas de transporte utilizam a mesma versão do formato JSON. As informações a seguir são apresentadas de forma resumida.

```json
{
  "version": 1, "event_type": "night_saved", "time": "2026-10-19T14:15:00Z",
  "date": "2026-10-18", "partial": false,
  "usage_minutes": 411, "ahi": 1.4, "leak_l_min": 8.5, "score": 93, "mask_count": 3
}
```

`time` indica a hora do evento em UTC e `date` a data do relatório de origem. O uso corresponde ao tempo de terapia e o IAH indica os eventos por hora. O vazamento total usa `total_leak_l_min` em vez de `leak_l_min`. Leituras ausentes ou não selecionadas são omitidas. Alterações de sessão e testes de conexão não incluem valores da noite. Envios automáticos e eventos de teste têm um `event_id` exclusivo, também enviado no cabeçalho HTTP `Idempotency-Key`. Atualizações de conexão incluem `connected`. Mensagens ao vivo podem incluir `pressure_cm_h2o`, `live_leak_l_min`, `respiratory_rate`, `tidal_volume_ml`, `minute_ventilation_l_min` até duas vezes por minuto.

Os endereços e as credenciais são armazenados no "Keychain" (cofre de senhas) deste dispositivo. É necessário o uso de HTTPS ou MQTTS, inclusive em redes locais. Os destinos existentes sem criptografia permanecem editáveis. A entrega automática, as tentativas e os testes são pausados até que um endpoint seguro seja fornecido. Webhooks não seguem redirecionamentos. O OpenSnooze envia diretamente para o destino escolhido e exclui detalhes da conta, IDs de hardware, sinais brutos e dados do HealthKit. O destino pode registrar ou armazenar os dados. As configurações de compartilhamento são mantidas mesmo após alterações nos relatórios. **Esquecer conexão** interrompe futuras transmissões e remove as credenciais salvas.

[Todos os guias](README.md)

---

<p align="center">
  <a href="../../../Guides/SmartHome.md">English</a>&nbsp; <a href="../../bg/Guides/SmartHome.md">Български</a>&nbsp; <a href="../../de/Guides/SmartHome.md">Deutsch</a>&nbsp; <a href="../../es/Guides/SmartHome.md">Español</a>&nbsp; <a href="../../fr/Guides/SmartHome.md">Français</a>&nbsp; <a href="../../it/Guides/SmartHome.md">Italiano</a>&nbsp; <a href="../../ja/Guides/SmartHome.md">日本語</a><br>
  <a href="../../ko/Guides/SmartHome.md">한국어</a>&nbsp; <strong>Português&nbsp;(Brasil)</strong>&nbsp; <a href="../../ru/Guides/SmartHome.md">Русский</a>&nbsp; <a href="../../fi/Guides/SmartHome.md">Suomi</a>&nbsp; <a href="../../uk/Guides/SmartHome.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/SmartHome.md">简体中文</a>
</p>
