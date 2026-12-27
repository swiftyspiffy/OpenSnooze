# Suporte do OpenSnooze

<p align="center">
  <a href="../../SUPPORT.md">English</a>&nbsp; <a href="../bg/SUPPORT.md">Български</a>&nbsp; <a href="../de/SUPPORT.md">Deutsch</a>&nbsp; <a href="../es/SUPPORT.md">Español</a>&nbsp; <a href="../fr/SUPPORT.md">Français</a>&nbsp; <a href="../it/SUPPORT.md">Italiano</a>&nbsp; <a href="../ja/SUPPORT.md">日本語</a><br>
  <a href="../ko/SUPPORT.md">한국어</a>&nbsp; <strong>Português&nbsp;(Brasil)</strong>&nbsp; <a href="../ru/SUPPORT.md">Русский</a>&nbsp; <a href="../fi/SUPPORT.md">Suomi</a>&nbsp; <a href="../uk/SUPPORT.md">Українська</a>&nbsp; <a href="../zh-Hans/SUPPORT.md">简体中文</a>
</p>

[OpenSnooze](../README.pt.md) · [Compatibilidade](COMPATIBILITY.md) · [Guias](Guides/README.md) · [Privacidade](PRIVACY.md)

Para obter ajuda passo a passo no aplicativo, abra **Ajustes → Guias**. Se você ainda estiver na tela de boas-vindas, toque em **Ajuda e comentários**.

## Encontrar uma noite que está faltando

1. Abra **Ajustes → Aparelhos → Mostrar noites de** e selecione **Todos os aparelhos**.
2. Verifique a data em que você foi para a cama, bem como a data em que você acordou. Uma sessão que se estendeu após o meio-dia pode aparecer como uma noite registrada na data anterior.
3. Para o AirSense 11, aguarde até que a terapia seja interrompida. Abra **Ajustes → Aparelhos → AirSense 11**, toque em **Ler os últimos 14 dias**, revise as datas e toque em **Salvar noites**.

[Verifique o último salvamento bem-sucedido](Guides/Daily.md#missing-night) · [Configure as opções de salvamento automático](Guides/Machines.md#airsense-11-pairing) · [Sincronize um iPhone e um iPad](Guides/Devices.md#sync-iphone--ipad)

## Conecte um dispositivo

- **AirSense 11.** Toque em **Buscar meu AirSense** e selecione sua máquina. O emparelhamento pode substituir uma conexão Bluetooth existente. Se você optar por mudar, insira todos os quatro dígitos da máquina, incluindo qualquer zero inicial. [Ajuda para emparelhamento](Guides/Machines.md#airsense-11-pairing)
- **Transcend Micro.** Após a terapia, feche o aplicativo MySleepDash e deixe o aparelho conectado na tomada. A luz verde indica que outro dispositivo está conectado. Se a luz estiver branca, pressione brevemente o botão Bluetooth. Quando a luz ficar azul, toque em **Buscar meu Micro**. [Verifique as opções de conexão](COMPATIBILITY.md#transcend-micro)
- **AirMini.** Sincronize primeiro com o aplicativo AirMini. Selecione uma data no painel principal, tire uma captura de tela mostrando a pontuação e todas as quatro linhas, e então escolha **AirMini** no OpenSnooze. [Revise e salve um dia de uso](Guides/Machines.md#airmini)
- **HMS-CPAP ou CpapDash.** Utilize o endereço direto do servidor HTTPS com um certificado que seu dispositivo confie. Redirecionamentos e links de acesso do Home Assistant não funcionarão. [Instruções de importação](Guides/Machines.md#getting-data-in)

## Importar um relatório do myAir

<a name="myair-account-zip"></a>

### Arquivo ZIP da conta myAir

Solicite uma cópia dos seus dados de conta no myAir. Salve o arquivo ZIP original na pasta "Arquivos" e mantenha-o compactado. No OpenSnooze, escolha a opção **Ajustes → Relatórios e arquivos → Importar de Arquivos**, selecione o arquivo ZIP e revise as datas. Se o arquivo estiver corrompido ou protegido por senha, solicite uma nova exportação.

<a name="myair-sleep-therapy-pdf"></a>

### Relatório de terapia do sono do myAir em PDF

Em um navegador, faça login no myAir e abra **Biblioteca → Relatório de terapia do sono**. Salve o arquivo PDF original de uma página na pasta "Arquivos". Escolha **Importar de Arquivos** no OpenSnooze. Arquivos digitalizados, capturas de tela, cópias reimpressas e arquivos PDF protegidos não funcionarão.

**Selecionou o arquivo errado?** Utilize o recurso **Ajustes → Relatórios e arquivos → Desfazer última importação** antes de fechar o aplicativo ou alterar os registros da máquina salvos. [Veja o que cada formato inclui](COMPATIBILITY.md#which-files-can-i-open)

## Obtenha ajuda com uma funcionalidade

- [Entenda a pontuação noturna e os gráficos](Guides/Nights.md)
- [Escolher os dados da notificação da manhã](Guides/Daily.md#morning-notification)
- [Conectar ao Home Assistant](Guides/HomeAssistant.md#connect-once) ou [resolver problemas quando uma rotina programada não é executada](Guides/HomeAssistant.md#trace-a-missed-routine)
- [Verifique a configuração do Tailscale quando o Home Assistant é aberto, mas as atualizações não aparecem](Guides/HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing)
- [Altere o idioma do aplicativo ou facilite a leitura do texto](Guides/Devices.md#appearance)
- [Faça um backup ou restaure meus relatórios](Guides/Daily.md#backup-and-restore)
- [Compartilhamento de controle e exclusão de dados salvos](PRIVACY.md#your-reports-and-devices)

## Entre em contato com o desenvolvedor

Após um erro, escolha **Ajuda e comentários → Enviar comentários** ou toque em **Reportar problema**. Inclua a versão do seu aplicativo, o que você tentou fazer e o que aconteceu. Você também pode usar o [formulário de feedback](https://opensnooze.app/feedback) ou enviar um e-mail para [swiftyspiffy@gmail.com](mailto:swiftyspiffy@gmail.com).

**Mantenha suas informações pessoais em sigilo.** Não inclua informações de saúde, relatórios, números de série, senhas, códigos de pareamento e endereços de webhook. Evite postar logs ou capturas de tela em discussões públicas no GitHub.

Você pode incluir detalhes técnicos, registros, capturas de tela e vídeos mesmo se solicitar uma resposta por e-mail. Nesse caso, seu endereço será salvo com todos os itens selecionados. Até 10 anexos, incluindo no máximo 2 vídeos de até 15 segundos cada. Confira se há informações privadas na imagem ou no áudio. [registros opcionais](Guides/Privacy.md#help-and-feedback) [Como os comentários são tratados](PRIVACY.md#diagnostics-and-feedback)
