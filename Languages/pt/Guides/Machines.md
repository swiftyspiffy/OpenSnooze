# Aparelhos e importação de dados

[Todos os guias](README.md) · [Importar um relatório](#getting-data-in) · [AirSense 11](#airsense-11-pairing) · [AirMini](#airmini) · [DreamStation 2](#dreamstation-2) · [Múltiplas máquinas](#multiple-machines) · [Manuais dos aparelhos](Hardware.md)

<a name="getting-data-in"></a>

## Obtendo dados

A partir de um relatório salvo, utilize **Ajustes → Aparelhos** para conectar um dispositivo ou **Ajustes → Relatórios e arquivos → Importar de Arquivos** para abrir um arquivo.

**Selecionou o arquivo errado?** Abra **Ajustes → Relatórios e arquivos → Desfazer última importação** para restaurar os relatórios anteriores deste dispositivo. A função "Desfazer" permanece ativa até que o aplicativo seja fechado ou os registros salvos da máquina sejam alterados. Além disso, ela remove as informações de equipamentos adicionados por meio dessa importação. Cópias que já foram enviadas ou sincronizadas não podem ser recuperadas e podem ser sincronizadas novamente.

Se você não encontrar seu aparelho, aplicativo ou tipo de arquivo, toque em **Solicitar** em **Aparelhos compatíveis** ou **Apps e arquivos compatíveis** na tela de boas-vindas. Insira a marca e o modelo, ou o nome do software, e revise sua solicitação antes de enviar.

- **AirSense 11 via Bluetooth**. Escolha **Aparelhos compatíveis → AirSense 11** na tela de boas-vindas ou **AirSense 11** em **Ajustes → Aparelhos** ou Equipamentos. Esta conexão de apenas leitura funciona diretamente do seu telefone ou iPad. Leia o [Instruções de emparelhamento](#airsense-11-pairing) antes de conectar.
- **ResMed AirMini**. Escolha **Aparelhos compatíveis → AirMini** na tela de boas-vindas ou **AirMini** em **Ajustes → Aparelhos** ou Equipamentos. Visualize uma captura de tela do painel ou insira os números para uma noite. Escolha **Importar de Arquivos** para exportar um arquivo JSON do airmini-sync.
- **Arquivo ZIP da conta myAir**. Solicite uma cópia dos seus dados de conta no myAir. Salve o arquivo ZIP original na pasta "Arquivos". No aplicativo OpenSnooze, toque em **Ajustes → Relatórios e arquivos → Importar de Arquivos**, escolha o arquivo ZIP sem descompactá-lo, verifique as datas e os números, e então toque em **Salvar noites**. Selecione **Exportação da conta myAir** em **Aparelhos** para visualizar as pontuações separadamente. O arquivo ZIP contém mais detalhes diários do que o arquivo PDF.
  - O OpenSnooze lê o uso diário, o AHI (eventos por hora), as pontuações e pontos do myAir, o número de máscaras utilizadas, as porcentagens de vazamento, as conquistas e as sequências de uso. As noites arquivadas com o número de usos registrados são exibidas. Registros excluídos e dias sem uso são ignorados. O AHI não informa o horário de cada evento.
  - Apenas as tabelas de terapia são lidas no seu dispositivo. Detalhes da conta, identificadores da máquina e outros registros de saúde são excluídos. Salvar o histórico em formato ZIP não acionará um novo alerta noturno nem um envio para a casa inteligente. Reimportar o mesmo arquivo ZIP atualizará as mesmas datas. Se você também importou um arquivo PDF, as noites registradas terão prioridade sobre as estimativas do gráfico.
- **Relatórios do myAir**. No site myAir, abra **Biblioteca**, faça o download do arquivo PDF em inglês **Relatório de terapia do sono** e salve-o na pasta "Arquivos". No aplicativo OpenSnooze, escolha **Ajustes → Relatórios e arquivos → Importar de Arquivos** ou **Importar de Arquivos** na tela de boas-vindas. Revise as datas, toque em **Verifique os resumos PDF** e, em seguida, em **Salvar noites**. O arquivo PDF original de uma página será exibido no seu dispositivo. Não é possível realizar digitalizações nem salvar cópias bloqueadas. Relatórios JSON da versão 1 compatível também funcionam.
  - Selecione o arquivo "myAir" em PDF sob o item **Aparelhos** e abra-o **Histórico → myAir PDF resumos** para visualizar os dados impressos de 30, 90 e 365 dias. As estimativas de uso diário são baseadas em até 365 dias de dados representados em gráficos. Os eventos diários por hora (AHI) são exibidos apenas para os últimos 30 dias. Os dias sem registro de uso são ignorados. O arquivo PDF não fornece horários individuais dos eventos, vazamentos diários ou pontuações noturnas.
  - O OpenSnooze verifica as posições e totais dos dados antes de importá-los. Ele armazena as leituras e resumos sem copiar seu arquivo PDF, nome ou número de série. Em **Todos os aparelhos**, uma noite registrada tem prioridade sobre as estimativas do arquivo PDF para aquela data. As estimativas do arquivo PDF não acionam o envio de informações para dispositivos de casa inteligente.
- **[HMS-CPAP / CpapDash](https://github.com/hms-homelab/hms-cpap)**. Escolha **HMS-CPAP**, insira o endereço direto do servidor, selecione o fuso horário utilizado pelo painel e toque em **Buscar e revisar**. Selecione até 365 resumos diários recentes e até 90 noites detalhadas. O aplicativo lê sessões, eventos, sinais, dados vitais e comparações opcionais com o myAir. Ele não edita o servidor. Uma noite completa ou parcial pode ser alterada na próxima atualização. As linhas que contêm apenas dados de oximetria são excluídas.
- **Transcend Micro**. Importe uma captura Bluetooth da Transcend ou escolha **Transcend Micro** na tela de Boas-vindas, **Ajustes → Aparelhos** ou Equipamentos. Após sua sessão, feche o MySleepDash e siga os passos ilustrados. Com o Micro conectado, verifique a luz acima do botão Bluetooth. Se estiver branca, pressione o botão brevemente. Verde indica que um dispositivo já está conectado. Quando estiver azul, toque em **Buscar meu Micro** e selecione sua máquina. Consulte o [Micro manual, páginas 12–14](https://cdn.shopify.com/s/files/1/0670/0272/8513/files/104149-Rev-F.pdf#page=12). Mantenha-se na tela enquanto ela lê o registro. Verifique a compatibilidade do seu modelo e firmware antes de usar o Bluetooth. Ele solicita apenas os códigos R01 e R02. As sessões concluídas são agrupadas por horário de início, de meio-dia local a meio-dia. A vazamento total inclui a ventilação da máscara. A estatística de vazamento noturna usa o percentil 95 das médias positivas de cinco minutos. O resumo em nuvem separado do MySleepDash contém totais de período e não pode restaurar eventos noturnos.
- **Arquivos do OpenSnooze**. Importe um backup completo em formato JSON ou um arquivo CSV noturno do OpenSnooze. Revise a fonte, o período de datas e o dispositivo de destino antes de salvar.

Um servidor HMS precisa estar acessível diretamente. Utilize uma origem HTTPS direta com um certificado confiável pelo sistema iOS. O protocolo HTTP é bloqueado, inclusive em redes locais. O aplicativo não aceita credenciais em URLs, redirecionamentos, caminhos e tokens de acesso do Home Assistant. Ele não instala nem configura uma integração com o Home Assistant.

<a name="airsense-11-pairing"></a>

## Emparelhamento do AirSense 11

**Verifique a conexão existente primeiro.** O [Integração Bluetooth com a plataforma "community AirSense"](https://github.com/maroliar/hass-resmed-airsense) informa que a máquina armazena apenas um emparelhamento. O emparelhamento com o OpenSnooze pode desconectar o myAir, outro dispositivo iOS ou o Home Assistant, e interromper automações. Se você depende dessa conexão, utilize a importação de arquivos ou o HMS-CPAP em vez disso. A simples leitura não altera o emparelhamento.

1. Toque na tela do AirSense para ativá-lo. O [Símbolo de Bluetooth no canto superior direito](https://document.resmed.com/documents/products/machine/airsense-11/user-guide/398291_airsense-11_user-guide_amer_multi.pdf#page=10) indica que um dispositivo está conectado. Se você deseja conectar outro dispositivo, feche o aplicativo conectado ou pause a conexão Bluetooth dele primeiro.
2. No OpenSnooze, toque em **Buscar meu AirSense** e selecione sua máquina. Confirme a conexão apenas se estiver pronto para substituir a conexão existente. Quando solicitado, insira os quatro dígitos exibidos pela máquina, incluindo qualquer zero inicial. Se o código estiver ausente, tente **+ Mais informações → Aplicativo myAir** em **Conectividade** ([Ajuda para o emparelhamento da ResMed](https://www.resmed.com/en-us/products/cpap/machines/airsense-11/)). Se a máquina exibir uma mensagem sobre vídeos de ajuste da máscara, toque em **OK**. Se ainda não houver código, cancele no OpenSnooze e tente novamente.
3. Para uma importação única, selecione **Ler os últimos 14 dias** e revise as datas. As leituras manuais são adicionadas ao histórico deste dispositivo. Utilize **Reconectar** para leituras futuras.
4. Para uso durante a noite, ligue o dispositivo **Manter conexão**. Você pode tocar em **OK** para alternar entre aplicativos ou bloquear a tela. O OpenSnooze solicita ao iOS que se reconecte a este dispositivo quando ele estiver novamente dentro do alcance. Selecione **Desconectar e parar a escuta** para interromper o monitoramento, incluindo os salvamentos automáticos. **Esquecer pareamento** remove a chave local.
5. Ligue **Salvar noites automaticamente** para verificar se há novas leituras após o término da terapia. Para enviar os resultados, selecione o destino e os campos em **Casa inteligente** e ative **Enviar após cada salvamento**. **Sessão iniciada** e **Sessão encerrada** são interruptores separados. Nenhum deles inclui medições.

<img src="Images/airSense.png" width="384" alt="Para salvamentos automáticos, tanto a opção &quot;Manter conectado&quot; quanto a opção &quot;Salvar noites automaticamente&quot; estão ativadas.">

O OpenSnooze verifica a máquina antes de salvar o emparelhamento e o identificador Bluetooth local no "Keychain" (cofre de senhas) deste dispositivo. A opção "Manter conectado" permite o acesso ao emparelhamento após o primeiro desbloqueio, mesmo quando o dispositivo está bloqueado. Desativar essa opção restaura a configuração que permite o acesso apenas quando desbloqueado. O monitoramento armazena o estado da sessão mais recente, o tempo e as leituras pendentes, juntamente com o emparelhamento. Códigos, chaves, IDs de histórico local e mensagens Bluetooth brutas são excluídos das exportações.

Após uma pausa, a máquina pode ainda estar registrando a última sessão. O OpenSnooze solicita três dias de resumos, verifica se existe um intervalo de uso da máscara completo e ignora transferências incompletas, leituras desatualizadas e pausas duplicadas. Ele tenta novamente com intervalos crescentes enquanto o iOS concede tempo, e verifica novamente tarefas pendentes em acordes subsequentes ou quando você reabre o aplicativo, por até oito tentativas em um dia. Iniciar outra sessão cancela a leitura pendente. Se os resultados permanecerem indisponíveis, tente **Ler os últimos 14 dias**. Um dia de relatório pode ainda estar marcado como parcial até que seja finalizado.

**Se você dormir além do meio-dia.** Os relatórios do AirSense registram minutos inteiros. Se um intervalo de máscara terminar no minuto 11:59 ou no minuto do meio-dia e o próximo relatório começar no minuto do meio-dia, o OpenSnooze os agrupa na noite original. Apenas os minutos registrados são considerados. Isso também funciona para relatórios previamente salvos, sem a necessidade de uma nova sincronização. Apenas o primeiro intervalo é movido, então as sessões subsequentes permanecem em sua data original. A linha do tempo, o uso, a contagem de máscaras e a pontuação estimada refletem a mudança. Quando o segundo relatório contém apenas a continuação, as taxas de eventos são ponderadas por minutos. Se ele incluir outra sessão, as taxas diárias da máquina permanecem com suas datas originais. Os percentis de vazamento e as leituras detalhadas sempre usam o dia original de registro. Os backups em formato JSON e a sincronização do dispositivo mantêm os dias originais da máquina.

As configurações automáticas de salvamento mantêm as datas mais antigas do mesmo período e fuso horário. Após reconectar o dispositivo enquanto o aplicativo está aberto ou ao retornar para o primeiro plano, um dispositivo inativo também pode preencher dados de até 14 dias, com um intervalo de 15 minutos entre as verificações bem-sucedidas. Transferências incompletas e intervalos não finalizados são ignorados. A recuperação não sintetiza transições em tempo real. Uma última noite alterada que terminou no dia anterior ainda pode acionar as ações selecionadas após o salvamento.

Abra **Ajustes → Conexão e atividade** para visualizar o link do AirSense, a última sincronização, o número de tentativas e os últimos 2.000 eventos locais. Defina uma duração mínima para o início ou permita uma pequena pausa antes de enviar o comando de parada. Por padrão, a sessão começa imediatamente e a pausa permitida é de 5 minutos. Se você retomar a terapia antes do fim desse prazo, o cronômetro continua sem contar a pausa. Uma transição atrasada requer uma nova leitura do dispositivo. Uma confirmação com mais de 90 segundos de atraso interrompe a rotina. Para o HMS, o tempo de resposta segue o intervalo de verificação em primeiro plano.

Ative **Leituras em tempo real** para solicitar a pressão da máscara, vazamento, frequência respiratória, volume corrente e ventilação minuto a cada cinco segundos durante a terapia. Os valores desaparecem após uma interrupção ou desconexão e são marcados como desatualizados após 20 segundos. Este fluxo experimental é independente dos resumos noturnos. Ele pode aumentar o consumo da bateria. Por padrão, essas leituras são temporárias.

Para as próximas noites, ative **Ajustes → Conexão e atividade → Leituras em tempo real → Salvar gráficos noturnos**. Mantenha a conexão durante a terapia e sincronize os dados posteriormente. O OpenSnooze armazena até 36 horas de dados na memória, com um máximo de uma captura por minuto. Uma sincronização salva apenas os dados das sessões gravadas a partir do dispositivo conectado. Os gráficos armazenados estão incluídos nas exportações em formato JSON. Desativar a gravação limpa o buffer temporário. Isso preserva os gráficos que já foram salvos. Interrupções podem causar lacunas, e interromper o aplicativo antes da sincronização pode resultar na perda de dados. Os resumos noturnos não conseguem reconstruir curvas de pressão ou vazamento anteriores.

O OpenSnooze se registra no [restauração de estado do Core Bluetooth](https://developer.apple.com/documentation/technotes/tn3115-bluetooth-state-restoration-app-relaunch-rules) ao ser iniciado. Se o sistema iOS recuperar memória, um evento Bluetooth pode reiniciar o aplicativo. Ele verifica a máquina salva, abre uma nova sessão autenticada e se inscreve novamente. Após fechar o aplicativo à força, abra o OpenSnooze novamente. Após reiniciar o dispositivo, desbloqueie-o primeiro. Uma máquina desconectada, um aplicativo suspenso ou uma rede indisponível podem atrasar ou impedir a entrega.

Os resumos incluem informações sobre o uso, intervalos de uso da máscara, índices respiratórios, vazamento em L/min, pressão e outras medições, quando disponíveis. As datas utilizam o dia de início do relatório e o fuso horário salvo neste dispositivo. O OpenSnooze utiliza o fuso horário do histórico correspondente, quando disponível; caso contrário, utiliza o fuso horário do telefone na primeira leitura. Se você alterar o relógio do dispositivo, verifique as datas em relação à exibição do próprio dispositivo. Um dia que ainda está em andamento é marcado como "parcial". O resumo do dispositivo omite a pontuação myAir, os horários individuais de eventos respiratórios e as formas de onda contínuas.

## DreamStation 2

Você pode ler as sessões concluídas no iPhone, iPad ou Mac. Esse recurso experimental não mostra dados em tempo real.

<img src="Images/dreamStation.png" width="308" alt="DreamStation 2 · PR BT · Verifique o código de pareamento.">

**Emparelhar pode substituir a conexão com o DreamMapper ou outro aparelho. Você pode pesquisar sem emparelhar.**

1. Após a terapia, feche o aplicativo DreamMapper e deixe seu aparelho DreamStation 2 conectado na tomada. Nas configurações do aparelho, verifique se o modo "Avião" está desligado. [Philips (PDF)](https://www.documents.philips.com/assets/20210407/2b047b7271df4cc39229ad0301343b57.pdf#page=2)
2. **Ajustes → Aparelhos → DreamStation 2 → Encontre meu DreamStation 2**. Escolha seu dispositivo DreamStation 2. Procure um nome que comece com "PR BT".
3. **Emparelhar e ler**. Confirme o código de seis dígitos nas duas telas em 30 segundos. Use o código do seu aparelho.
4. Mantenha esta tela aberta. Ler sessões antigas pode demorar alguns minutos. Revise as noites antes de salvar.

São necessários resumos das sessões. Os detalhes são opcionais. Um registo de adesão não suportado interrompe a leitura. As hipopneias alternativas ficam fora do IAH. A pressão fornecida e a pressão média do intervalo aparecem separadamente. Após uma interrupção, volte a ligar. Anular restaura apenas os dados locais. A posição de leitura no aparelho pode já ter avançado.

## AirMini

**Ler via Bluetooth** Após a terapia, feche o app AirMini e selecione seu aparelho. Se a leitura for interrompida, reconecte e tente de novo. As noites salvas são mantidas.

As amostras de fuga de ar a cada minuto recebidas por Bluetooth são convertidas de L/s para L/min. Compare a mesma noite com o relatório original. Para arquivos JSON sem unidade, a interpretação continua sendo L/min.

**Verificar estado do aparelho** Opcional. Lê a versão e os ajustes para mostrar o estado atual. Nada é salvo.

No aplicativo AirMini da ResMed, permita que o dispositivo sincronize, e então selecione uma data em [Painel de controle](https://document.resmed.com/documents/products/machine/airmini/patient-ehelp/airmini_patient-ehelp-ios_row_eng.pdf#page=13). Tire uma captura de tela mostrando a data, a pontuação e as quatro linhas de pontuação. No OpenSnooze, selecione a captura de tela e verifique todos os campos antes de salvar. O Apple Vision lê capturas de tela em inglês localmente. O OpenSnooze armazena apenas os valores que você aprova. Você pode inserir os números manualmente para outros idiomas. Se a data estiver faltando o ano, o OpenSnooze sugere uma data apenas quando o dia da semana, o mês e o dia correspondem a uma noite nos últimos 30 dias.

Salvar adiciona ou atualiza uma data no relatório atual do painel AirMini. Outros dispositivos permanecem em **Ajustes → Aparelhos**. Uma pontuação de vedação da máscara nunca é considerada como uma taxa de vazamento medida.

Para obter mais detalhes, utilize **Importar de Arquivos** com o arquivo [airmini-sync](https://github.com/adityachandak287/airmini-sync) sleep_data.json. O OpenSnooze agrupa as sessões de uso da máscara concluídas com base no horário de início, de meio-dia local a meio-dia. Ele calcula eventos por hora a partir dos registros de início e fim da apneia e hipopneia, e do tempo gasto nessas sessões. A estatística de vazamento utiliza o percentil 95 das amostras de um minuto disponíveis. A pressão, o vazamento e os eventos respiratórios aparecem quando disponíveis. Não há alertas de sessão em tempo real para o AirMini.

<a name="experimental-usage-log"></a>

### Importar registro de uso

Experimental. Escolha um arquivo de texto salvo do feedback do AirMini. Confira datas e horas antes de salvar. Datas já registradas no AirMini são ignoradas. O arquivo pode conter números de série e é lido no dispositivo. São aceitas até 30 datas. Os testes usaram apenas dados simulados.

`2026-12-12 Usage: 6h 15m`

<a name="multiple-machines"></a>

## Múltiplas máquinas

<img src="Images/machines.png" width="384" alt="Em &quot;Mostrar noites de&quot;, a opção &quot;Todos os aparelhos&quot; está selecionada para exibir tanto os aparelhos para uso doméstico quanto os para viagens.">

1. [Adicionar ou importar](#getting-data-in) Primeiro, adicione a máquina principal e, em seguida, adicione a sua máquina de viagem. Na tela de importação, utilize **Salvar como outro dispositivo** se uma correspondência sugerida for, na verdade, um dispositivo separado. Toque em **Salvar noites**.
2. Em **Ajustes → Aparelhos**, toque em cada dispositivo e escolha **Personalizar**. Experimente "Casa" com um ícone de casa e "Viagem" com um ícone de avião. Escolha uma cor para cada um. O ícone e a cor permanecerão associados a este dispositivo.
3. Em **Mostrar noites de**, selecione **Todos os aparelhos** para visualizar ambos os históricos juntos. Escolha uma única máquina para ver suas leituras originais. A mesma seleção está disponível em "Noite" e "Histórico".

Novas importações mantêm o histórico existente. Arquivos de relatórios individuais mais antigos são lidos ao iniciar o aplicativo. Os IDs de emparelhamento do AirSense permanecem armazenados localmente. Relatórios com diferentes fusos horários são mantidos separados para evitar que viagens alterem uma data registrada.

Todos os aparelhos exibem uma linha por data de relatório. Sessões não sobrepostas com intervalos completos são somadas, e o índice de apneia-hipopneia (AHI) é ponderado por minutos quando ambas as fontes o fornecem. As pontuações e os percentis de vazamento não podem ser reconstruídos para uma noite dividida. Quando os intervalos se sobrepõem ou o horário é desconhecido, o relatório mais longo é exibido e rotulado. Quando uma sessão AirSense ultrapassa o meio-dia, um resumo correspondente do myAir pode repetir os minutos transferidos para a noite anterior. Todos os aparelhos contam esses minutos uma vez quando a linha do tempo Bluetooth confirma a divisão e os totais diários originais correspondem. Escolha um aparelho individual para verificar os dados originais. Vazamento total e vazamento têm tendências separadas e nunca são calculados em média.

Os históricos do AirSense podem ser vinculados novamente após uma alteração de pareamento ou restauração de backup. Isso requer uma correspondência única com leituras completas e cronometradas idênticas em pelo menos duas datas, o mesmo tipo de aparelho e fuso horário, e sem leituras conflitantes. As datas distintas e os gráficos salvos são preservados. As duplicatas existentes são verificadas durante o carregamento, utilizando o pareamento atual. Registros ambíguos e novas importações, explicitamente salvos como aparelhos separados, permanecem separados.

[Todos os guias](README.md)

---

<p align="center">
  <a href="../../../Guides/Machines.md">English</a>&nbsp; <a href="../../bg/Guides/Machines.md">Български</a>&nbsp; <a href="../../de/Guides/Machines.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Machines.md">Español</a>&nbsp; <a href="../../fr/Guides/Machines.md">Français</a>&nbsp; <a href="../../it/Guides/Machines.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Machines.md">日本語</a><br>
  <a href="../../ko/Guides/Machines.md">한국어</a>&nbsp; <strong>Português&nbsp;(Brasil)</strong>&nbsp; <a href="../../ru/Guides/Machines.md">Русский</a>&nbsp; <a href="../../fi/Guides/Machines.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Machines.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Machines.md">简体中文</a>
</p>
