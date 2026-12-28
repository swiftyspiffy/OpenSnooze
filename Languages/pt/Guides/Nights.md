# Seu relatório da noite

[Todos os guias](README.md) · [Leia uma noite](#reading-a-night) · [Pontuação](#opensnooze-estimate) · [Diário e equipamentos](#journal-and-equipment) · [Modo de cabeceira](#bedside-mode) · [Notificações](#notifications)

<a name="reading-a-night"></a>

## Leitura noturna

Deslize na tela de resultados ou use as setas de data para navegar entre as noites registradas. Toque na data para abrir o calendário. Os círculos indicam as pontuações em uma escala de 100. Se o relatório não tiver pontuações, os blocos exibirão o tempo de terapia. Toque na pontuação para ver seus detalhes. O céu reflete a hora local do seu dispositivo.

Toque na pontuação para ver uma análise detalhada em animação, quando todos os quatro componentes estiverem disponíveis. Pequenos gráficos ao lado das quatro medições mostram sete datas de registro, deixando espaços para leituras ausentes. Os ícones do calendário usam um contorno tracejado para noites parciais, datas escuras e sem detalhes para registros ausentes e um ícone de avião para indicar o uso de um aparelho portátil. O ícone de avião indica que a fonte dos dados foi um AirMini ou Transcend Micro, mesmo que você estivesse em casa.

Toque em **O que mudou?** em uma noite concluída para compará-la com até 30 noites anteriores. Cada medição requer pelo menos cinco noites anteriores com o mesmo valor. A faixa sombreada no histórico mostra a metade central de suas próprias medições. Uma linha sólida aparece quando esses valores coincidem. A faixa descreve seu histórico e não define uma meta de tratamento.

Arraste para a direita **Cronologia da noite** ou toque **Próximo evento** para ver o que aconteceu naquele momento. Os dados salvos e os estágios de sono disponíveis seguem o mesmo marcador de tempo. Abra **Comparar sinais noturnos** ou **Fases do sono** e arraste em um gráfico para alinhar as leituras. Para comparar estágios, é necessário acesso ao Apple Health. Os dados requerem amostras com data e hora, importadas ou provenientes de um dispositivo AirSense com as opções **Leituras em tempo real** e **Salvar gráficos noturnos** ativadas. Apenas as médias diárias não são suficientes para gerar uma linha do tempo. As datas seguem o relatório original. As horas são exibidas no fuso horário do dispositivo.

**Detalhes da noite** Exibe até três informações importantes. Para o AirSense 11, essas informações são a frequência respiratória típica (mediana), o vazamento da máscara e a pressão da máscara, quando disponíveis. A pontuação de vedação da máscara ainda utiliza o percentil 95 do vazamento. Toque no cartão para visualizar os minutos de terapia por hora, disponíveis em tempo real ou a partir de dados importados, e a lista completa de leituras. Apenas as sessões com horários de início e fim conhecidos contribuem para o gráfico horário.

Abra **Noite → … → Comparar noites** e toque em qualquer uma das datas para alterá-las. **Personalizar noite** permite arrastar os cartões para reorganizá-los ou tocar em um para fixá-lo ou ocultá-lo. O layout permanece neste dispositivo. **Marcos** mostra as conquistas obtidas a partir de noites completas no histórico da máquina selecionada, juntamente com marcos importados. O OpenSnooze mantém as datas, cria seus próprios títulos e descrições e usa uma mensagem genérica para marcos que não reconhece. Isso se aplica também a históricos salvos e novas exportações. Uma "noite de viagem" refere-se a uma noite registrada em um Transcend Micro ou AirMini. Você pode consultar as 16 conquistas do app para uma máquina ou para todas sem alterar a seleção na tela “Noite”.

No iPad, uma janela ampla mantém o calendário ao lado do relatório. Use Command–Esquerda e Command–Direita para navegar entre os dias. O histórico oferece mais espaço para os gráficos, e as seções "Configurações" e "Equipamento" utilizam duas colunas quando possível. Janelas menores retornam a uma única ordem de leitura. Para ter o mesmo histórico em ambos os dispositivos, ative a sincronização próxima ou transfira um backup JSON do OpenSnooze. Cada dispositivo mantém sua própria cópia.

**Ajustes → Personalizar noite → Só os números**

Mostra uso, eventos e vazamento. Suas conquistas ficam no histórico. **Restaurar meu layout**

Toque em **Eventos / hora** para ver a contagem por tipo ou em **Fuga de ar** para ver o gráfico em torno do maior valor. Em **Detalhes da noite**, veja a média e os extremos das amostras de pressão disponíveis.

**Explorar gráficos → Compartilhar gráfico** · **Histórico → Compartilhar gráfico**

Só esta imagem será compartilhada. Datas, nomes dos aparelhos e notas ficam de fora.

<a name="opensnooze-estimate"></a>

## Estimativa do OpenSnooze

O **Estimativa do OpenSnooze** é nossa própria pontuação, em uma escala de 100. O OpenSnooze calcula essa pontuação no seu dispositivo, com base em relatórios Bluetooth novos e previamente salvos do AirSense 11. Toque na pontuação na tela "Noite" para ver como as quatro leituras são combinadas. As pontuações fornecidas por outros aplicativos podem ser diferentes e mantêm seus rótulos de origem originais.

| Medida | Pontos |
| --- | --- |
| Tempo de uso | Menos de 60 minutos valem 0 ponto. Caso contrário, divida os minutos por 6 e arredonde para o inteiro mais próximo (0,5 para cima). Máximo de 70 pontos. |
| Percentil 95 de vazamento | Abaixo de 17 L/min, são 20 pontos. Desconte 1 ponto aos 17 L/min e mais 1 a cada 2 L/min adicionais, até chegar a 0 aos 55 L/min. |
| Eventos / hora | Comece com 5 pontos e desconte 1 ponto ao atingir cada limite (7, 10, 13, 16 e 19). |
| Número de vezes que você colocou e tirou a máscara | 1–2 → 5 · 3 → 4 · 4 → 3 · 5 → 1 · 6+ → 0 |

Um dia em branco que ainda está em andamento é ignorado quando uma noite anterior está disponível. Um dia com uso zero resulta em 0. Uma noite com uso requer todas as quatro medições. O OpenSnooze preserva as pontuações fornecidas e deixa relatórios incompatíveis, incluindo o total de vazamentos e sessões combinadas, sem pontuação. A estimativa segue suas configurações existentes para widgets, notificações, e compartilhamento com dispositivos inteligentes. Carregar noites anteriores não as envia novamente.

Na tela "Noite" e no histórico, o círculo se preenche proporcionalmente à pontuação. A lua muda de um crescente violeta para azul em 80, verde-menta em 90 e pêssego em 97. O OpenSnooze atribui uma lua dourada completa quando a pontuação é 100. A animação respeita a opção "Reduzir movimento". Noites parciais utilizam uma redação provisória. Um índice de apneia-hipopneia (IAH) acima de 5 ou um vazamento da máscara no percentil 95 de pelo menos 24 L/min indicam a necessidade de uma análise mais detalhada do valor correspondente. A regra de vazamento exclui o vazamento total. A pontuação descreve a terapia registrada e não pode medir a qualidade do sono.

<a name="journal-and-equipment"></a>

## Diário e equipamentos

- **Noite → … → Diário do sono** Salva as etiquetas e uma nota para a data selecionada, permitindo que sejam acessadas em diferentes dispositivos. Em **Histórico → Jornal & comparações**, selecione uma etiqueta para comparar as noites de terapia concluídas com outras entradas do diário. As datas sem registro não são incluídas.
- **Equipamento → Registo de equipamentos e peças de reposição** Registra o primeiro uso e as substituições de peças pela máquina. Insira a data exibida no primeiro relatório referente a essa peça. O indicador de uso contabiliza todos os minutos registrados naquela máquina a partir da última substituição, incluindo noites parciais. Expanda a seção da peça e toque em uma data para comparar até 14 noites de terapia completas antes e depois dela. A data de alteração é considerada como "após". Você também pode comparar qualquer data do histórico.
- Expanda a seção e toque em **Reservas e objetivo de utilização** para contabilizar as peças extras que você possui. Escolha **Notificar quando baixa** para definir um lembrete no nível desejado. Ao registrar uma substituição, deixe **Tome uma das minhas peças de reposição** marcado se você utilizou uma peça extra. Inserir a mesma data duas vezes utiliza apenas uma peça extra.
- O registro de uso e o histórico de equipamentos permanecem neste dispositivo em um arquivo protegido, excluído de backups, exportações de relatórios, feedback e sincronização com outros dispositivos. Excluir todos os relatórios remove tanto o registro de uso quanto o histórico de equipamentos. Excluir um equipamento remove seus componentes, mas mantém as entradas do registro de uso que foram compartilhadas.

- **Diário do sono → Nome da máscara** · **Equipamento → Comparar máscaras** Indique a máscara usada em cada entrada do diário. Só contam as noites completas e sem conflitos neste histórico. Diferenças não comprovam uma causa.
- **Histórico → Jornal & comparações → Descanso e terapia** Compare as médias dos últimos 90 dias do relatório por avaliação matinal. Só contam as noites completas e avaliadas. Diferenças não comprovam uma causa. **Incluir sono do app Saúde da Apple**

<a name="bedside-mode"></a>

## Modo de cabeceira

<img src="Images/bedside.png" width="384" alt="Um relógio com tela escura exibindo 10:30, com a opção &quot;Manter tela ligada&quot; ativada.">

1. [Conecte seu dispositivo AirSense 11](Machines.md#airsense-11-pairing) e ligue **Manter conexão**.
2. Abra **Noite → … → Modo de cabeceira** ou **Ajustes → Conexão e atividade → Modo de cabeceira**. Toque no nome exibido na tela e escolha **Relógio silencioso** para definir um fundo preto.
3. Toque no ícone do sol para ajustar o brilho. Ligue o dispositivo **Manter a tela ligada** e mantenha o modo "Noturno" ativado. O OpenSnooze memoriza a configuração deste dispositivo e mantém a tela ligada enquanto a terapia está em andamento.

**No iPhone Duo** Coloque o telefone dentro de uma estrutura protetora, com a tela externa voltada para você. Permita a rotação na horizontal. O relógio, o tempo da sessão e o status da conexão aparecem em um fundo preto. Este layout atualiza o relógio a cada minuto. Toque na tela para exibir os controles. Para usar o layout padrão, toque no nome da tela e desative **Modo de tenda na paisagem**. Esta opção também se aplica ao modo de tela horizontal compacta em outros iPhones.

Abra **Ajustes → Personalizar o dispositivo** ou toque **Personalizar** no modo "À beira da cama". Comece com "Moonrise", "Relógio silencioso", "Leituras em tempo real" ou "Orbit". As setas alternam os designs. Toque no nome do design para adicionar, duplicar, renomear, restaurar ou remover um design. Em **Disposição**, arraste os itens para reorganizá-los ou toque em um para movê-lo para cima ou para baixo e alterar seu tamanho, alinhamento ou cor. Toque na visualização para ver dados de exemplo em tamanho real. **Salvar** salva seus designs e seleção neste dispositivo. **Lecturas** altera o que é exibido. Os dados em tempo real ainda exigem a ativação de **Ajustes → Conexão e atividade → Leituras em tempo real**.

Durante a terapia, os controles laterais desaparecem após oito segundos. Toque na tela para que eles reapareçam. O VoiceOver e o Switch Control mantêm os controles visíveis. O céu utiliza a hora local para simular o crepúsculo e um suave brilho matinal. O fundo permanece preto. Ambas as opções são ajustáveis individualmente para cada tela, em **Personalizar o dispositivo**.

Durante uma interrupção na conexão Bluetooth, o modo "Ao Lado da Cama" indica que está verificando a terapia por até dois minutos. Se a mesma máquina confirmar que a terapia está em andamento durante esse período, o cronômetro mantém o horário de início original. Um intervalo mais longo inicia um novo cronômetro quando a terapia é detectada novamente. Sair do modo "Ao Lado da Cama" ou interromper a terapia libera a tela. As opções "Tela de Bloqueio" e "Modo de Espera" utilizam a configuração separada de "Atividade em Tempo Real".

## Relatórios e alertas

**Noite** exibe a duração da terapia, pontuações disponíveis e pontos dos componentes, contagens de eventos, intervalos de tempo, medições e uma lista de eventos. As estimativas locais, as pontuações CpapDash e as pontuações importadas do myAir têm rótulos separados. As medições ausentes permanecem em branco. Selecione um sinal e, em seguida, toque no gráfico para examinar sua amostra mais próxima. Os gráficos utilizam dados fornecidos pela fonte selecionada. Por exemplo, um arquivo de resumo não pode fornecer uma forma de onda respiratória. Toque na pontuação para ver a distribuição dos pontos ou em uma métrica para obter uma explicação, a leitura mais recente e um gráfico de 14 dias. As alterações são comparadas com a noite anterior, com o uso registrado, ignorando dias em branco e medições incompatíveis. A lua e as estrelas se movem enquanto o aplicativo está ativo, a menos que a opção "Reduzir Movimento" esteja ativada.

**Fases do sono** Exibe uma prévia quando o Apple Health fornece dados de sono. Toque para conectar, alterar a fonte ou comparar com as sessões de terapia registradas. Esta visualização, que é apenas para leitura, começa ao meio-dia local no fuso horário de relatórios, seleciona uma fonte por vez e conta períodos de sono sobrepostos apenas uma vez. Exclui as entradas de "na cama" e mantém as amostras do Health fora das exportações.

**Histórico** Possui um calendário, uma lista, comparações de 7/30/90/365 dias e um arquivo PDF para o período selecionado. As médias incluem apenas as noites em que essa medição foi registrada. As tendências do sinal calculam a média das amostras para cada noite, antes de calcular a média entre as noites. Não há interpolação para preencher as noites ausentes. As sequências e conquistas são exibidas quando disponíveis.

As linhas tracejadas fornecem contexto. O [Referência para estudo do sono em adultos](https://pmc.ncbi.nlm.nih.gov/articles/PMC10359192/) representa 5 eventos por hora. O [Referências sobre vazamentos inesperados no dispositivo ResMed](https://pmc.ncbi.nlm.nih.gov/articles/PMC5447296/) se aplica ao percentil 95º noturno para máscaras nasais e de cobertura total. O vazamento total inclui o fluxo da válvula e utiliza a média própria do usuário. As linhas de uso e de ativação/desativação da máscara explicam as regras de pontuação estimadas, quando aplicável. Essas comparações não definem metas de tratamento individuais.

<a name="notifications"></a>

### Notificações

Na tela de boas-vindas, toque em **Ajustes → Notificações** ou **Ajuda e comentários → Notificações**. Cada alerta é opcional. Escolha um, edite o título, a mensagem e o som, e depois toque em **Ativar**. **Enviar esta visualização como teste** envia um teste único sem ativar a programação. Qualquer pessoa que possa ver as visualizações da tela de bloqueio poderá ver a mensagem e os números. Novos alertas mantêm os resultados privados. Ative **Mostrar meus dados** para escolher as informações a serem exibidas, ou desative-o para omitir datas e números. As seleções existentes são preservadas. Verifique também o seu texto personalizado.

- **Adicionar resumo** e **Adicionar resumo** permitem configurar até quatro horários adicionais, cada um com dias, horários, textos, leituras e sons separados. Abra um horário adicional para editá-lo ou removê-lo.
- **Relatório perdido** Verifica a data de relatório de ontem na visualização selecionada. Escolha um horário após o seu horário habitual de despertar. Toque no lembrete para verificar o status da conexão e, em seguida, em **Conectar ou recuperar noites** para visualizar o histórico do AirSense. Os lembretes são programados com uma semana de antecedência e são atualizados sempre que você abre o aplicativo e salva os relatórios.
- **Resumo do sono** pode ser entregue em um horário local todos os dias ou em dias selecionados. Por exemplo, escolha terça-feira e sexta-feira às 8h. O próximo resumo utiliza a noite mais recente, com data igual ou posterior ao dia programado anterior. Se não houver um relatório válido, essa entrega será ignorada.
- **Depois de salvar um relatório** Inicia um temporizador para uma importação confirmada ou para um salvamento automático do AirSense. Escolha as horas e os minutos, ou defina como zero para entrega imediata. Um salvamento mais recente substitui o resumo pendente. Os dias da semana selecionados se aplicam à entrega, incluindo atrasos que ultrapassam a meia-noite.
- **Depois de uma sessão de terapia terminar** utiliza uma interrupção detectada pelo AirSense 11 ou HMS-CPAP. Uma reinicialização cancela a espera. Com **Manter conexão** ativado e as leituras selecionadas, o OpenSnooze solicita ao AirSense um relatório correspondente. Se o salvamento automático estiver desativado, a leitura preenche apenas a notificação. Não salva nem encaminha um relatório. Para o HMS-CPAP, salve um relatório novo durante a espera. Se houver atraso, a mensagem pode incluir o tempo da sessão que o OpenSnooze observou quando **Duração** está selecionado. Um relatório correspondente pode atualizar essa mensagem silenciosamente por duas horas, se ela ainda estiver no Centro de Notificações. Fechar a conexão antes de uma interrupção impede a detecção.
- **Resumo de 7 dias** Calcula a média das leituras disponíveis para cada medição, considerando os sete dias anteriores ao dia selecionado. Dias ausentes são ignorados. Para que um resumo seja gerado, é necessário que pelo menos uma noite tenha sido registrada. "Duração" refere-se ao tempo de uso do aparelho. AHI (Índice de Apneia-Hipopneia), vazamento, pontuação e o número de vezes em que a máscara foi ligada/desligada aparecem apenas quando estão disponíveis e selecionados. Noites incompletas são identificadas.
- Em **Hora de dormir**, ative **Ignorar se a terapia já começou** para ignorar o próximo lembrete quando o OpenSnooze detectar o uso do AirSense 11 ou da terapia HMS-CPAP nas seis horas anteriores. O monitoramento deve estar ativo. O OpenSnooze agenda o mesmo dia da semana para a semana seguinte e restaura sua programação recorrente em uma sessão posterior ou ao acessar o aplicativo.
- **Hora de dormir** e **Cuidados de equipamentos** são repetidos nos dias da semana selecionados até serem desativados. **Datas de substituição** utiliza os mesmos lembretes das 9h do que o equipamento. Você também pode personalizar alertas para um relatório salvo e para o início e o fim de uma sessão.

O OpenSnooze agenda notificações localmente. Os resumos programados utilizam relatórios salvos. Eles não sincronizam automaticamente um dispositivo nem buscam novos dados no momento da entrega. Alterar o relatório selecionado atualiza os resumos do calendário. Remover um dispositivo limpa os lembretes de equipamentos. Remover todo o histórico também desativa os resumos e os lembretes agendados.

O monitoramento AirSense acompanha as mudanças de estado e verifica novamente a cada minuto quando está em primeiro plano. O monitoramento em segundo plano é opcional e depende de atualizações via Bluetooth. Uma perda de conexão nunca é considerada uma interrupção. Se a terapia terminou durante uma interrupção, a reconexão pode recuperar a noite correspondente sem precisar reproduzir uma automação. Testes de ajuste da máscara e testes de uso não são incluídos. **HMS-CPAP → Assistir a esta sessão** verifica o endpoint em tempo real a cada 15 segundos enquanto essa tela está aberta e ativa. A primeira observação e as reconexões estabelecem uma linha de base. O HMS (Health Monitoring System) verifica se a terapia é pausada quando o telefone está bloqueado.

[Todos os guias](README.md)

---

<p align="center">
  <a href="../../../Guides/Nights.md">English</a>&nbsp; <a href="../../bg/Guides/Nights.md">Български</a>&nbsp; <a href="../../de/Guides/Nights.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Nights.md">Español</a>&nbsp; <a href="../../fr/Guides/Nights.md">Français</a>&nbsp; <a href="../../it/Guides/Nights.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Nights.md">日本語</a><br>
  <a href="../../ko/Guides/Nights.md">한국어</a>&nbsp; <strong>Português&nbsp;(Brasil)</strong>&nbsp; <a href="../../ru/Guides/Nights.md">Русский</a>&nbsp; <a href="../../fi/Guides/Nights.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Nights.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Nights.md">简体中文</a>
</p>
