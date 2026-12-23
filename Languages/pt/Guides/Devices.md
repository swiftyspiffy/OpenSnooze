# Dispositivos e preferências

[Todos os guias](README.md) · [Sincronização próxima](#sync-iphone--ipad) · [iPhone Duo](#iphone-duo) · [Apple Watch e widgets](#apple-watch-widgets-and-shortcuts) · [Aspeto](#appearance) · [Idiomas](#languages)

<a name="sync-iphone--ipad"></a>

## Sincronização iPhone & iPad

<img src="Images/sync.png" width="384" alt="Tanto no seu iPhone quanto no seu iPad, ative a opção &quot;Sincronizar relatórios próximos&quot;.">

1. Utilize a mesma conta da Apple em ambos os dispositivos. Ative "Senhas e Chaveiro" no iCloud e ligue o Wi-Fi.
2. No iPhone, abra **Ajustes → Sincronização iPhone & iPad** e ligue **Sincronizar relatórios por proximidade**. Permita o acesso à rede local.
3. Abra o OpenSnooze no iPad e escolha **Sincronização iPhone & iPad** na tela de boas-vindas ou nas configurações. Ative a mesma opção. Mantenha ambos os aplicativos abertos e desbloqueados próximos um do outro até que ambos exibam **Conexão**. O primeiro emparelhamento pode levar alguns minutos.
4. Após a primeira sincronização bem-sucedida, você pode ativar **Tente no fundo** em ambos os dispositivos. Mantenha o Wi-Fi, o Bluetooth e a atualização em segundo plano ativados. O OpenSnooze poderá então tentar sincronizar enquanto você usa outros aplicativos, mesmo com o bloqueio de aplicativos ativado. Por padrão, os dispositivos também devem estar desbloqueados.
5. Para abrir o OpenSnooze no iPad e manter o iPhone bloqueado, ative **Sincronize enquanto este iPhone estiver bloqueado** no telefone. Isso é opcional e é uma configuração independente em cada dispositivo. Após reiniciar, desbloqueie o dispositivo uma vez antes de tentar a sincronização em segundo plano.
6. Para uma atualização imediata, abra ambos os aplicativos próximos um do outro. **Sincronizar agora** reinicia a busca. Se a conexão falhar, verifique a permissão de rede local e tente usar a mesma rede Wi-Fi em ambos os dispositivos. Cada dispositivo continua funcionando offline.

Ao abrir qualquer um dos aplicativos, um identificador Bluetooth rotativo é exibido brevemente quando a sincronização em segundo plano está habilitada. O outro dispositivo pode reconhecê-lo usando uma varredura filtrada. O Bluetooth nunca transmite relatórios. Cada dispositivo também solicita informações curtas [oportunidades de atualização em segundo plano](https://developer.apple.com/documentation/backgroundtasks/choosing-background-strategies-for-your-app) e pode finalizar uma troca em andamento ou tentar novamente após um salvamento local. O iOS controla a descoberta e o agendamento. Quando ambos os aplicativos estão em segundo plano, seus períodos de execução devem se sobrepor, o que pode atrasar a sincronização. Após fechar o aplicativo à força, abra-o novamente. **Última sincronização** registra a troca mais recente confirmada neste dispositivo.

Apenas o iPhone gera a chave de pareamento aleatória. [iCloud Keychain](https://developer.apple.com/documentation/security/ksecattrsynchronizable) compartilha essa chave entre os dispositivos. O OpenSnooze não armazena relatórios no iCloud, em conformidade com [Diretriz de Avaliação do Aplicativo 5.1.3(ii)](https://developer.apple.com/app-store/review/guidelines/#health-and-health-research). O pareamento é ativado opcionalmente em cada dispositivo. Desativá-lo interrompe a conexão local e mantém o item da Chave Compartilhada. Uma alteração na chave de pareamento pausa a sincronização até que você verifique a Conta Apple, desative e reactive a chave.

A sincronização bloqueada mantém uma cópia da chave de emparelhamento, acessível apenas pelo dispositivo, após o primeiro desbloqueio. Ela verifica essa chave em relação ao emparelhamento original na instalação atual. Quando desbloqueada, o OpenSnooze sempre verifica o item do iCloud Keychain. Quando o aplicativo detecta uma chave alterada ou ausente, ele desativa a sincronização bloqueada. Desativar a sincronização bloqueada, a sincronização em segundo plano ou a sincronização por proximidade remove a cópia local e restaura as proteções normais de relatório.

Os dispositivos se descobrem utilizando o Bonjour e transferem diretamente os históricos da máquina salvos através de uma conexão TLS autenticada mutuamente. Isso inclui nomes das máquinas, noites, eventos registrados, leituras, gráficos, equipamentos e conquistas. Amostras, credenciais Bluetooth, dados do Apple Health, configurações do dispositivo, regras de alerta e destinos de casas inteligentes permanecem locais. Você pode deixar o AirSense conectado ao seu iPhone. Uma noite replicada não pode reproduzir uma rotina de casa inteligente ou um alerta de sessão.

O OpenSnooze compara blocos semanais, valida cada bloco alterado e salva a biblioteca combinada de forma atômica. Alterações durante a transferência acionam uma nova tentativa a partir da cópia local mais recente. Noites completas têm prioridade sobre leituras provisórias. Dispositivos ambíguos permanecem separados. Blocos verificados podem ser reutilizados mesmo durante interrupções de conexão, enquanto os aplicativos permanecem ativos, utilizando até 32 MB de memória. A troca suporta até 256 MB de dados de noites codificados por biblioteca e 128 MB por bloco semanal. Históricos maiores podem ser transferidos separadamente usando Relatórios e arquivos.

Excluir um dispositivo mantém uma cópia do outro dispositivo intacta e impede que o histórico removido seja sincronizado novamente enquanto essa biblioteca existir. Limpar o último relatório desativa a sincronização próxima e limpa a lista de exclusões. Reativar a sincronização pode restaurar dados do outro dispositivo.

## iPhone Duo

Em dispositivos iOS 27.1 e versões posteriores, as seções "Boas-vindas", "Noite", "Histórico" e o calendário utilizam as áreas de dobra e câmera reportadas pelo SwiftUI. Abra o dispositivo para manter duas páginas visíveis. Uma dobra vertical posiciona as páginas lado a lado, enquanto uma dobra horizontal as empilha. Cada página rola de forma independente. Na tela principal, o mesmo conteúdo é exibido, seguindo uma única ordem de leitura.

Toque em um sinal ou na linha do tempo para comparar as leituras no momento selecionado. A comparação deixará espaços onde um canal não possui amostras próximas. Toque em "Limpar" para retornar ao resumo. Em "Histórico", escolha uma barra para visualizar uma noite e abrir o relatório completo. O intervalo de tempo, a noite selecionada e o sinal selecionado permanecem fora do layout da página, que pode ser alterado.

<a name="apple-watch-widgets-and-shortcuts"></a>

## Apple Watch, widgets e Atalhos

**Ajustes → Em um relance → Galeria de widgets** Apresenta todas as oito opções de widgets com os seus resultados salvos. Escolha entre um fundo claro ou escuro e defina o tamanho para a tela inicial ou a tela de bloqueio. Abrir a galeria não altera as opções de compartilhamento.

**Ajustes → Em um relance** Possui permissões separadas para cada uma das seguintes funcionalidades.

- **Apple Watch** Utiliza o WatchConnectivity para enviar os últimos 14 dias do calendário da visualização selecionada para o seu Apple Watch. Visualize os detalhes noturnos e a média de sete dias sem precisar abrir uma segunda conexão CPAP. Quando você desativa o compartilhamento, verifique o aviso de remoção pendente até que o Apple Watch confirme a remoção. Você também pode usar **Despejam este relógio → Limpa e pausa** diretamente no Apple Watch. Ele permanece pausado até que você o retome.
- **Pontuação da noite** Mantém os três campos existentes. **Widgets detalhados** Permite visualizar, de forma resumida, o tempo de terapia, AHI (Índice de Apneia-Hipopneia), vazamentos, status da máscara (ligada/desligada), "Minha semana", "Duas semanas" e "Noite". Os widgets detalhados e a visualização no "Watch" exibem a data, duração, pontuação, AHI, tipo e valor do vazamento, status parcial e número de máscaras. Os nomes dos dispositivos, credenciais, linhas do tempo de eventos e amostras do HealthKit são excluídos. O suporte para a tela de bloqueio depende do tamanho do widget.
- **Atalhos** Permite visualizar um resumo autenticado ou uma única medição da noite mais recente. O atalho de conexão abre a tela de status. Valores ausentes nunca são substituídos por zeros.
- **Atividade em tempo real** Exibe o tempo decorrido desde que uma sessão do AirSense foi detectada. O aplicativo deve estar ativo para iniciar a contagem. O fim da sessão e a perda de conexão interrompem a contagem. O sistema pode interromper a contagem antecipadamente.

<a name="appearance"></a>

## Aspeto

Abra **Ajustes → Aparência e bloqueio** para alternar entre os modos Sistema, Claro e Escuro. O OpenSnooze acompanha as configurações do seu dispositivo por padrão.

**Ajustes → Aparência e bloqueio → Leitura confortável** Aumenta o tamanho mínimo do texto, oferece mais espaço para os controles e simplifica os rótulos dos gráficos. Os tamanhos de texto do sistema maiores ainda se aplicam. A mesma página possui chaves separadas para **Alto contraste**, **Saudação matinal**, **Animações de marcos** e **Vibrações de marcos**.

<a name="languages"></a>

## Idiomas

O OpenSnooze acompanha o idioma do seu dispositivo. Para usar um idioma diferente no seu iPhone ou iPad, abra **Ajustes → Aparência e bloqueio → Idioma** no OpenSnooze. Escolha o seu idioma na página de configurações do iOS que será aberta. Se a opção não estiver disponível, adicione um segundo idioma em **Ajustes → Geral → Idioma e Região** primeiro.

A interface suporta os idiomas: inglês, búlgaro, finlandês, francês, alemão, italiano, japonês, coreano, português (Brasil), russo, chinês simplificado, espanhol e ucraniano. O inglês é o idioma padrão. Alterar o idioma não afeta suas anotações, notificações personalizadas e leituras salvas. Os formatos de importação e os nomes dos eventos de casa inteligente permanecem os mesmos.

[Todos os guias](README.md)

---

<p align="center">
  <a href="../../../Guides/Devices.md">English</a>&nbsp; <a href="../../bg/Guides/Devices.md">Български</a>&nbsp; <a href="../../de/Guides/Devices.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Devices.md">Español</a>&nbsp; <a href="../../fr/Guides/Devices.md">Français</a>&nbsp; <a href="../../it/Guides/Devices.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Devices.md">日本語</a><br>
  <a href="../../ko/Guides/Devices.md">한국어</a>&nbsp; <strong>Português&nbsp;(Brasil)</strong>&nbsp; <a href="../../ru/Guides/Devices.md">Русский</a>&nbsp; <a href="../../fi/Guides/Devices.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Devices.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Devices.md">简体中文</a>
</p>
