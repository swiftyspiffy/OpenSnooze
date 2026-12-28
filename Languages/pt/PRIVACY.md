# Política de privacidade do OpenSnooze

<p align="center">
  <a href="../../PRIVACY.md">English</a>&nbsp; <a href="../bg/PRIVACY.md">Български</a>&nbsp; <a href="../de/PRIVACY.md">Deutsch</a>&nbsp; <a href="../es/PRIVACY.md">Español</a>&nbsp; <a href="../fr/PRIVACY.md">Français</a>&nbsp; <a href="../it/PRIVACY.md">Italiano</a>&nbsp; <a href="../ja/PRIVACY.md">日本語</a><br>
  <a href="../ko/PRIVACY.md">한국어</a>&nbsp; <strong>Português&nbsp;(Brasil)</strong>&nbsp; <a href="../ru/PRIVACY.md">Русский</a>&nbsp; <a href="../fi/PRIVACY.md">Suomi</a>&nbsp; <a href="../uk/PRIVACY.md">Українська</a>&nbsp; <a href="../zh-Hans/PRIVACY.md">简体中文</a>
</p>

[OpenSnooze](../README.pt.md) · [Compatibilidade](COMPATIBILITY.md) · [Suporte](SUPPORT.md)

> Tradução com auxílio de software. [Política publicada em inglês](https://opensnooze.app/privacy)

Esta política abrange o aplicativo OpenSnooze e **opensnooze.app**. As referências a "este site" e ao rodapé do mesmo se referem a opensnooze.app.

OpenSnooze é um aplicativo gratuito e independente, criado por Cole Jelinek. Não é necessário criar uma conta no OpenSnooze. Não vendemos seus dados, não exibimos anúncios e não rastreamos você em outros aplicativos e sites de empresas.

**Seus relatórios permanecem nos seus dispositivos, a menos que você escolha compartilhá-los.** O aplicativo pode enviar, opcionalmente, informações sobre o uso e feedback para opensnooze.app. Nenhuma das opções é obrigatória para usar o aplicativo.

<a name="your-reports-and-devices"></a>

## Seus relatórios e dispositivos

O gráfico PNG contém dados da terapia sem datas, nomes de aparelhos ou notas. O PDF combinado inclui os nomes dos aparelhos. Se você optar por isso, as horas de sono do app Saúde da Apple são comparadas às avaliações matinais de até 90 dias apenas na memória do dispositivo.

Você pode manter informações sobre várias máquinas, comparar seus históricos e adicionar notas e detalhes dos equipamentos. Seu diário do sono e o registro de equipamentos de cada máquina permanecem neste dispositivo. Ambos são excluídos dos backups, exportações de relatórios, feedback e sincronização com dispositivos próximos. Os relatórios utilizam a proteção de arquivos da Apple, e a pasta de relatórios é excluída dos backups. O OpenSnooze não salva o número de série da sua máquina nos relatórios. Alguns arquivos e atualizações pendentes permanecem acessíveis ao aplicativo mesmo quando o dispositivo está bloqueado após a primeira desbloqueio, permitindo que determinados recursos de fundo funcionem.

Para excluir relatórios e lembretes salvos, abra **Ajustes → Relatórios e arquivos → Remover todos os relatórios e lembretes**. Desative a sincronização próxima em ambos os dispositivos primeiro e remova os relatórios em cada um. Uma cópia em outro dispositivo pode ser sincronizada novamente. Ambas as opções de remoção limpam seu diário, registro de peças, atividades locais e logs do desenvolvedor, lembretes e envios pendentes. **Remover** mantém a função de escuta Bluetooth e o compartilhamento em tempo real conforme configurado. **Remover e parar de compartilhar** também desativa o monitoramento e os envios automáticos. Remover uma máquina apaga o registro de peças dela, mas mantém as entradas do diário compartilhadas. Isso não apaga a máquina, seus arquivos originais, exportações salvas separadamente ou cópias já entregues.

**Ajustes → Aparência e bloqueio** Permite que você exija o Face ID, o Touch ID ou o código de acesso do dispositivo. Isso protege a interface do aplicativo. Deixa as conexões em segundo plano, o Apple Watch, os widgets, os Atalhos, as notificações e as Atividades em Direto sob seus próprios controles.

## Exportação de dados da conta myAir e relatórios em PDF

O [Arquivo ZIP da conta myAir](SUPPORT.md#myair-account-zip) pode conter informações pessoais, identificadores do dispositivo, notificações e outras informações de saúde, além dos seus registros noturnos. O [relatório de terapia em PDF](SUPPORT.md#myair-sleep-therapy-pdf) pode incluir seu nome, data de nascimento e o número de série do aparelho. Mantenha ambos os arquivos em particular.

Este site não aceita o envio de arquivos. Não inclua arquivos ZIP, seus arquivos individuais, o arquivo PDF e as capturas de tela desses registros ao fornecer feedback. Em caso de problemas de importação, informe-nos qual formato você utilizou, a versão do aplicativo e a mensagem de erro.

A partir do arquivo ZIP, o OpenSnooze lê apenas os registros noturnos, as conquistas e as sequências de uso armazenados no seu dispositivo. Ele ignora outros arquivos no arquivo. Os IDs de conta e os números de série dos aparelhos não são incluídos no histórico salvo.

Para arquivos PDF, o OpenSnooze salva os resumos e as estimativas diárias sem armazenar o próprio arquivo PDF, seu nome, data de nascimento ou número de série. A exclusão de relatórios no OpenSnooze mantém seus arquivos originais na pasta "Arquivos".

## As conexões que você escolher

- **Bluetooth.** O OpenSnooze lê os relatórios do AirSense 11 ou Transcend Micro. A conexão com o AirSense pode substituir outra conexão. A chave do AirSense permanece no "Keychain" (chaveiro) deste dispositivo. Selecione **Esquecer pareamento** para removê-la. A função opcional de monitoramento pode detectar alterações na sessão e salvar relatórios enquanto o aplicativo está em segundo plano. Ao salvar uma leitura via Bluetooth, o OpenSnooze memoriza este Micro neste dispositivo. Se a última noite foi registrada por este Micro, o app verifica se há noites concluídas enquanto está aberto. A opção “Sincronizar após a terapia” permite a reconexão em segundo plano e salva novas sessões sem revisão. Um arquivo local protegido mantém os relatórios até o desbloqueio do dispositivo.
- **DreamStation 2 Bluetooth** · Os relatórios podem incluir o número da sessão e a contagem de eventos por período de utilização da máscara. O identificador Bluetooth e as posições de leitura ficam neste dispositivo. O número de série e o código de emparelhamento não são guardados.
- **AirMini Bluetooth** · **Verificar estado do aparelho** Opcional. Lê a versão e os ajustes para mostrar o estado atual. Nada é salvo.
- **Câmera e fotos.** A digitalização de um [Código de pareamento com o Home Assistant](Guides/HomeAssistant.md#connect-once) e a leitura de uma imagem do painel do AirMini ocorrem neste dispositivo. O OpenSnooze não envia essas imagens. Enviar uma captura de tela com feedback é uma opção separada.
- **HMS-CPAP.** O aplicativo faz solicitações de relatórios via HTTPS para o servidor que você inserir. O operador desse servidor pode visualizar essas solicitações.
- **Apple Health.** Com a devida permissão, o aplicativo lê os estágios do sono para comparar com os tempos de terapia neste dispositivo. Ele não grava informações no aplicativo "Saúde" nem inclui dados do "Saúde" em relatórios, atualizações para casas inteligentes, contagens de uso ou registros. Revogue a permissão no aplicativo "Saúde".
- **Sincronize com iPhone e iPad.** Quando habilitado em ambos os dispositivos, todo o histórico salvo da máquina, incluindo nomes, datas, gráficos e leituras, é transferido diretamente entre eles por meio de uma conexão criptografada. Apenas uma chave de pareamento aleatória utiliza o iCloud Keychain. O OpenSnooze não armazena registros de saúde no iCloud. Após a primeira sincronização, você pode habilitar as transferências em segundo plano e, em seguida, permitir [sincronização com a tela bloqueada](Guides/Devices.md#sync-iphone--ipad) individualmente em cada dispositivo. Desative essas opções em **Ajustes → Sincronização iPhone & iPad**.

## Compartilhamento opcional com dispositivos de casa inteligente

Abra de **Ajustes → Casa inteligente** a [Adicionar um destino](Guides/SmartHome.md#set-up-a-destination). Você pode escolher diferentes dispositivos, eventos e leituras para cada conexão. O aplicativo envia os dados diretamente para o seu webhook HTTPS ou para um broker MQTT criptografado. O endereço e as credenciais são salvos no "Keychain" (cofre de senhas) deste dispositivo. Mantenha os links de pareamento, os códigos QR e os detalhes do broker em particular.

As atualizações noturnas podem incluir a data do relatório, o status parcial, o horário de envio, os minutos de terapia, o vazamento, a pontuação, o número de eventos respiratórios por hora e a contagem de máscaras. As atualizações também podem identificar a origem da pontuação e como o aplicativo lidou com uma divisão de intervalo ao meio-dia. Outras opções podem enviar informações sobre alterações de sessão e conexão, juntamente com os horários, ou dados em tempo real como pressão, vazamento, frequência respiratória, volume corrente e ventilação. A seleção de máquinas individuais pode incluir um modelo e um identificador aleatório específico para aquele dispositivo. O [OpenSnooze integração](https://github.com/swiftyspiffy/hass-opensnooze) pode criar um dispositivo para o Home Assistant para cada máquina identificada. Com a opção "Todas as máquinas", o dispositivo móvel recebe os valores mais recentes aceitos. O aplicativo exclui os números de série das máquinas e as amostras do Apple Health.

Por padrão, o compartilhamento automático está desativado. As mensagens automáticas pendentes são protegidas no seu dispositivo. As atualizações de sessão e conexão expiram após 90 segundos, e as atualizações noturnas após 24 horas. As leituras em tempo real não são repetidas. Se você ativar a opção "Enviar após cada salvamento", os salvamentos automáticos do AirSense podem ser enviados sem solicitação, mesmo quando o dispositivo está bloqueado. A entrega pode ser atrasada ou não ocorrer. **Os eventos de teste utilizam dados de exemplo, mas podem acionar rotinas reais.**

Qualquer pessoa com acesso ao serviço receptor pode visualizar ou manter esses detalhes. Para interromper o compartilhamento, desative os interruptores ou utilize **Esquecer conexão**. Para a descoberta MQTT, remova os sensores primeiro. Exclua as cópias no destino separadamente. Para revogar um URL de pareamento com o Home Assistant, remova a entrada do telefone em "Dispositivos e serviços". Esquecer apenas no telefone mantém o URL ativo. O histórico do gravador e os backups podem reter as leituras. [Substituição de um endereço com vazamento e gerenciamento de dados armazenados](https://github.com/swiftyspiffy/hass-opensnooze/blob/main/SECURITY.md).

## O que outros podem ver

Em **Ajustes → Em um relance**, você pode escolher o que compartilhar com widgets, Atalhos e Apple Watch. O widget de pontuação pode exibir a data, o uso, a pontuação, a fonte e o status parcial. Os widgets detalhados e o Apple Watch podem usar até 14 dias de resultados. Ao desativar o compartilhamento com o Apple Watch, confirme a ação ou use "Limpar este Apple Watch" → "Limpar e pausar". Os widgets podem manter a última exibição até serem atualizados. Um atalho da Siri pode falar os resultados em voz alta após a autenticação. [Escolha quais telas podem exibir os resultados](Guides/Devices.md#apple-watch-widgets-and-shortcuts). As Atividades em Direto podem mostrar a duração da sessão. As notificações locais podem aparecer na tela de bloqueio e no Apple Watch. Revise sua mensagem e **Mostrar meus dados** nas Notificações.

As exportações em formatos CSV, JSON e PDF podem conter informações de saúde não criptografadas e nomes dos aparelhos. Você decide onde salvá-las e quem as recebe. Cópias compartilhadas seguem as próprias regras de privacidade e exclusão do serviço de recebimento.

## Contagens de uso opcionais

O compartilhamento está desativado, a menos que você o habilite. Escolha **Não, obrigado** para ignorar essa opção. Para desativá-lo posteriormente e limpar as contagens de mensagens não enviadas, vá para **Ajuda e comentários → Privacidade e compartilhamento**.

Se você concordar, o aplicativo enviará informações resumidas sobre o número de inicializações, visualizações de amostras, importações salvas e erros, juntamente com a versão e a compilação do aplicativo. As versões mais recentes também incluem o número de visualizações de telas selecionadas e os tipos de erros, como problemas de conexão. O aplicativo solicitará novamente antes de compartilhar informações adicionais.

As contagens não incluem dados de saúde, nomes, identificadores de dispositivos, detalhes da máquina, horários de eventos, mensagens de erro reais e feedback. Mantemos totais diários por um ano. Somamos o número de visualizações de tela e os tipos de erros em todas as versões do aplicativo. Não é possível separar a contribuição de uma única pessoa do total.

<a name="diagnostics-and-feedback"></a>

## Diagnóstico e feedback

O aplicativo armazena localmente os 2.000 registros de atividade mais recentes para solucionar problemas de conexão e transmissão. Limpe-os em **Conexão e atividade**. Para obter mais detalhes, **Sobre o OpenSnooze → Solução de problemas** permite gravar por 15 minutos, 1 hora ou 12 horas. Interrompa a gravação antecipadamente usando o indicador de gravação. Até 2.000 registros adicionais permanecem no seu dispositivo até serem limpos ou substituídos por registros mais recentes. Interromper uma gravação não a envia.

Revise sua mensagem antes de enviar. Solicitar uma resposta por e-mail é opcional e está desativado por padrão. Você pode incluir detalhes técnicos, registros, capturas de tela e vídeos mesmo se solicitar uma resposta por e-mail. Nesse caso, seu endereço será salvo com todos os itens selecionados. Até 10 anexos, incluindo no máximo 2 vídeos de até 15 segundos cada. Confira se há informações privadas na imagem ou no áudio. Um registro selecionado inclui todas as entradas elegíveis mantidas no momento da revisão, mesmo que o visualizador seja filtrado. As versões mais recentes excluem as entradas de envio de feedback e mostram o tempo decorrido desde o primeiro evento incluído. Versões mais antigas podem incluir horários. O tempo, os tipos de conexão, as contagens de processamento, os atrasos e os erros podem revelar a duração da sessão e o uso do aplicativo. Os registros excluem leituras, senhas, endereços de rede e códigos de pareamento. Relatórios e registros de saúde não são anexados automaticamente.

Mesmo sem um endereço de e-mail, suas palavras ou imagens podem identificá-lo. Não inclua nomes, informações de contato, senhas e informações médicas. Remova esses elementos das capturas de tela também. Um endereço de resposta vincula você à sua mensagem. Relatórios mais antigos também podem incluir anexos com um endereço de e-mail. O [formulário do site](https://opensnooze.app/feedback) aceita texto e um endereço de e-mail de resposta opcional. Cole analisa as submissões para suporte e melhorias. Um alerta privado vincula a um novo relatório sem a mensagem, e-mail, imagem ou logs. Comentários, anexos e notas internas estão programados para serem excluídos após 90 dias e podem ser removidos antes.

Para solicitar acesso, correção ou exclusão antecipada de seus dados, entre em contato [entre em contato com Cole](mailto:swiftyspiffy@gmail.com?subject=OpenSnooze%20privacy), informando a data aproximada e o assunto. Não é necessário reenviar seus dados de saúde. Uma solicitação sem informações de contato pode ser difícil de identificar. Limpar seus registros locais não recupera uma solicitação enviada.

Os serviços que auxiliam na operação do OpenSnooze devem proteger os dados pessoais com o mesmo rigor. Os serviços aos quais você se conecta ou para os quais envia arquivos são entidades separadas. Revise suas políticas de privacidade antes de compartilhar informações.

## Análise de dados do site (opcional)

O Google Analytics está desativado, a menos que você escolha a opção **Permitir análises** no rodapé. Se você concordar, o Google recebe o nome e o endereço da página pública, informações sobre o navegador e o dispositivo, e seu endereço IP quando você se conecta. Excluímos strings de consulta, preenchimentos de formulários, relatórios do aplicativo e páginas de administração. O Google usa cookies de análise próprios para reconhecer visitas repetidas. Os recursos de publicidade estão desativados.

Lembramos da sua escolha por 180 dias em um cookie de preferência próprio. Selecione **Alterar → Mantenha distância** no rodapé para desativar a análise de dados e limpar esses cookies de análise. Essa escolha é independente do compartilhamento de estatísticas de uso no aplicativo.

## Este site e o suporte..

O formulário de feedback carrega o Cloudflare Turnstile para verificar se há spam, utilizando informações do navegador e da rede. A área administrativa privada utiliza cookies de autenticação. A demonstração utiliza dados simulados e é executada localmente no seu navegador. Não há upload de relatórios. O Cloudflare e o servidor de hospedagem processam informações padrão das requisições, como o seu endereço IP e a página solicitada. O Cloudflare também monitora o tráfego e erros de rede para operar o serviço.

Se você [Envie-nos um e-mail](mailto:swiftyspiffy@gmail.com?subject=OpenSnooze%20privacy), recebemos seu endereço de e-mail e sua mensagem para que possamos responder. Por favor, não inclua informações de saúde, relatórios e códigos de pareamento.
