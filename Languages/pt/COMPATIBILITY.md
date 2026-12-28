# Compatibilidade com o OpenSnooze

<p align="center">
  <a href="../../COMPATIBILITY.md">English</a>&nbsp; <a href="../bg/COMPATIBILITY.md">Български</a>&nbsp; <a href="../de/COMPATIBILITY.md">Deutsch</a>&nbsp; <a href="../es/COMPATIBILITY.md">Español</a>&nbsp; <a href="../fr/COMPATIBILITY.md">Français</a>&nbsp; <a href="../it/COMPATIBILITY.md">Italiano</a>&nbsp; <a href="../ja/COMPATIBILITY.md">日本語</a><br>
  <a href="../ko/COMPATIBILITY.md">한국어</a>&nbsp; <strong>Português&nbsp;(Brasil)</strong>&nbsp; <a href="../ru/COMPATIBILITY.md">Русский</a>&nbsp; <a href="../fi/COMPATIBILITY.md">Suomi</a>&nbsp; <a href="../uk/COMPATIBILITY.md">Українська</a>&nbsp; <a href="../zh-Hans/COMPATIBILITY.md">简体中文</a>
</p>

[OpenSnooze](../README.pt.md) · [Guias](Guides/README.md) · [Suporte](SUPPORT.md) · [Privacidade](PRIVACY.md)

Você precisa de um iPhone ou iPad com iOS ou iPadOS 18 ou versões mais recentes. O aplicativo opcional para Apple Watch requer um iPhone emparelhado e watchOS 11 ou versões mais recentes. Para experimentar o aplicativo sem um aparelho, selecione **Explorar noites de exemplo** na tela de boas-vindas.

## Quais aparelhos posso usar?

### ResMed AirSense 11

[Conectar via Bluetooth](Guides/Machines.md#airsense-11-pairing) Permite visualizar dados de até 14 dias de uma vez ou salvar automaticamente os dados de novas noites. As atualizações da sessão em tempo real estão disponíveis enquanto o dispositivo estiver conectado.

**Você já está utilizando o myAir ou o Home Assistant via Bluetooth?** A conexão do seu dispositivo AirSense 11 com o OpenSnooze pode substituir a conexão existente. Apenas a leitura dos dados não altera a conexão. Para manter a sua conexão, importe um arquivo ou utilize o seu servidor HMS-CPAP existente.

Os resumos do AirSense 11 incluem informações sobre o uso, intervalos de uso da máscara, pressão, vazamentos e eventos por hora, quando disponíveis. O OpenSnooze pode [estimar uma pontuação](Guides/Nights.md#opensnooze-estimate) utilizar esses dados. Para coletar gráficos durante as próximas sessões, ative **Leituras em tempo real** e **Salvar gráficos noturnos**.

### Philips DreamStation 2

[Bluetooth Experimental](Guides/Machines.md#dreamstation-2) · Você pode ler as sessões concluídas no iPhone, iPad ou Mac. Esse recurso experimental não mostra dados em tempo real. Emparelhar pode substituir a conexão com o DreamMapper ou outro aparelho. Você pode pesquisar sem emparelhar.

São necessários resumos das sessões. Os detalhes são opcionais. Um registo de adesão não suportado interrompe a leitura.

### Transcend Micro

[Leia os registros de sessões concluídas via Bluetooth](Guides/Machines.md#getting-data-in) após a terapia. O firmware do seu aparelho determina quais dados estão disponíveis. As atualizações da sessão em tempo real não estão disponíveis.

### ResMed AirMini

As amostras de fuga de ar a cada minuto recebidas por Bluetooth são convertidas de L/s para L/min. Compare a mesma noite com o relatório original. Para arquivos JSON sem unidade, a interpretação continua sendo L/min.

[Importar registro de uso](Guides/Machines.md#experimental-usage-log) O arquivo pode conter números de série e é lido no dispositivo. São aceitas até 30 datas. Os testes usaram apenas dados simulados.

[Importar uma captura de tela do painel em inglês](Guides/Machines.md#airmini), digite os valores manualmente ou use um arquivo JSON do airmini-sync. O No iPhone e no iPad, você pode testar a leitura do AirMini via Bluetooth após a terapia se o iOS permitir o acesso. Não há dados em tempo real.

### HMS-CPAP e CpapDash

[Conecte-se ao seu servidor via HTTPS](Guides/Machines.md#getting-data-in) Permite visualizar até 365 resumos diários e 90 noites com informações detalhadas. As atualizações em tempo real funcionam apenas enquanto **Assistir a esta sessão** estiver aberto e a tela estiver ativa.

<a name="which-files-can-i-open"></a>

## Quais arquivos posso abrir?

Na tela de boas-vindas, escolha **Importar de Arquivos** ou selecione a opção **Ajustes → Relatórios e arquivos**. Verifique as datas e o equipamento de destino antes de salvar.

- **[Arquivo ZIP da conta myAir](SUPPORT.md#myair-account-zip)** Inclui resumos noturnos, pontuações, contagem de máscaras, conquistas e taxas disponíveis de vazamentos e eventos respiratórios. Não inclui os horários individuais dos eventos.
- **[Relatório de terapia do sono do myAir em PDF](SUPPORT.md#myair-sleep-therapy-pdf)** Inclui resumos impressos. O OpenSnooze estima até 365 dias de uso e 30 dias de eventos por hora, com base nos gráficos. Utilize o arquivo PDF original em inglês, de uma página.
- **[myAir JSON](Guides/Machines.md#getting-data-in)** Importa as leituras noturnas em relatórios compatíveis, versão 1.
- **[AirMini JSON](Guides/Machines.md#airmini)** Um arquivo "airmini-sync" `sleep_data.json` pode incluir informações como tempo de uso, eventos respiratórios, pressão e vazamento.
- **[JSON ou CSV do OpenSnooze](Guides/Daily.md#backup-and-restore)** Restaura um relatório salvo, exibindo detalhes disponíveis a partir de arquivos JSON ou totais diários a partir de arquivos CSV. O arquivo PDF do agendamento é para compartilhamento.

## O que mais posso conectar?

- [Apple Health](Guides/Daily.md#sleep-stages) Adiciona estágios do sono a uma noite salva quando os horários se sobrepõem. Não consegue gerar um relatório de CPAP por conta própria.
- [Sincronização próxima](Guides/Devices.md#sync-iphone--ipad) Permite que um iPhone e um iPad compartilhem relatórios salvos sem que ambos os dispositivos precisem ser conectados à mesma máquina.
- [Home Assistant](Guides/HomeAssistant.md) e [MQTT, Node-RED e n8n](Guides/Workflows.md) podem receber leituras ou eventos selecionados. Eventos ao vivo exigem uma fonte de transmissão em tempo real. A entrega pode sofrer atrasos ou não ocorrer.

Para outros modelos ou tipos de arquivo, toque em **Solicitar** abaixo de **Aparelhos compatíveis** ou **Apps e arquivos compatíveis** na tela de boas-vindas. Para obter ajuda específica para o seu aparelho, consulte o [manuais do fabricante](Guides/Hardware.md).
