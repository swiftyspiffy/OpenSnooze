# Guias para o dia a dia

[Todos os guias](README.md)

<a name="morning-notification"></a>

## Notificação da manhã

O OpenSnooze pode usar o fim da terapia como um sinal para despertar. Ele não consegue determinar se você está acordado ou apenas fazendo uma pausa. Veja como configurar uma mensagem amigável que aparecerá dez minutos após o seu AirSense 11 ser desligado.

<img src="Images/morning.png" width="384" alt="Após o término de uma sessão, a opção &quot;Selecionar&quot; é escolhida. Aguarde dez minutos. A duração e a pontuação são verificadas.">

1. [Conecte seu dispositivo AirSense 11](Machines.md#airsense-11-pairing). Em **Ajustes → Aparelhos → AirSense 11**, ligue **Manter conexão**. Ligue **Salvar noites automaticamente** se você também quiser manter o relatório no Histórico.
2. Abra **Ajustes → Notificações → Resumo do sono**. Escolha **Depois de uma sessão de terapia terminar**, defina **Aguarde** para **0 horas, 10 minutos** e selecione os dias desejados.
3. Ligue o dispositivo **Mostrar meus dados** e selecione **Duração**, **Pontuação**, **AHI** ou **Fuga de ar** para visualizar seus resultados. Mantenha o título padrão para uma saudação matinal ou adicione suas próprias palavras. Toque em **Ocultar tudo** para ocultar os números da sua tela de bloqueio.
4. Toque em **Enviar esta visualização como teste**. Permita as notificações, caso seja solicitado. Verifique a redação e, em seguida, toque em **Ativar**. Realizar um teste sozinho não altera a programação.

Se você iniciar a terapia novamente durante o período de espera, o OpenSnooze cancelará o resumo pendente. Se você selecionou leituras, o OpenSnooze solicitará que o aparelho as forneça. Se o relatório ainda estiver sendo gerado, você poderá ver a quantidade de terapia que o OpenSnooze registrou, caso tenha selecionado a opção **Duração**. Deixe a notificação no Centro de Notificações para permitir que leituras posteriores a substituam silenciosamente.

**Prefere uma mensagem instantânea?** Escolha **Ajustes → Notificações → Sessão encerrada** e escreva uma mensagem curta, sem números. Deixe esta opção desativada se você deseja apenas o resumo com atraso.

**Importando relatórios?** Selecione **Depois de salvar um relatório** em **Resumo do sono**. O temporizador começa a contar quando você salva, mesmo que você importe os dados à tarde. Você pode escolher um tempo de espera de zero minutos.

<a name="scheduled-reports"></a>

## Relatórios programados

<img src="Images/schedule.png" width="384" alt="Um horário específico é selecionado, sendo 8h da manhã nas terças e sextas-feiras.">

- **Terças e sextas-feiras pela manhã.** Abra **Ajustes → Notificações → Resumo do sono → Em um tempo determinado**. Defina **8h00** e toque nos botões correspondentes aos dias até que apenas terça-feira e sexta-feira estejam selecionados. Ative **Mostrar meus dados** se desejar, escolha suas configurações, e então toque em **Ativar** ou **Salvar alterações.**.
- **Um resumo semanal.** Abra **Ajustes → Notificações → Resumo de 7 dias**. Selecione apenas a segunda-feira, escolha um horário e ative a função. O resumo exibe as médias das leituras disponíveis dos últimos sete dias.

Use **Adicionar resumo** ou **Adicionar resumo** para manter horários separados para os dias de semana e fins de semana, cada um com suas próprias configurações. Toque em um horário para editá-lo ou removê-lo. Uma entrega sem um relatório válido é ignorada.

<a name="equipment-reminders"></a>

## Lembretes de equipamentos

<img src="Images/supplies.png" width="384" alt="Um lembrete para todos os domingos às 9h da manhã para verificar sua máscara, mangueira e suprimentos.">

1. Abra **Ajustes → Notificações → Cuidados de equipamentos**.
2. Escolha um dia e horário, como a manhã de domingo. Crie um lembrete como "Verificar máscara, mangueira e suprimentos".
3. Tente **Enviar esta visualização como teste**, e depois toque em **Ativar**.

Se o relatório importado exibir datas futuras de substituição, abra **Equipamento → Datas de substituição** e toque em **Recordação da data de vencimento** para a peça que você deseja. Toque em **Anulação de lembrete** para interromper o processo.

<a name="ask-siri"></a>

## Pergunte à Siri

<img src="Images/siri.png" width="384" alt="Com os Atalhos ativados, diga &quot;Siri, leia meu último registro noturno no OpenSnooze&quot;.">

1. Salve um relatório real e abra **Ajustes → Em um relance**. Ligue **Atalhos**.
2. Em um local reservado, diga "Siri, leia meu último registro noturno no OpenSnooze". Desbloqueie seu dispositivo, se solicitado.
3. Primeiramente, preste atenção à data. O atalho exibe a última noite salva do dispositivo selecionado. Ele não inicia uma nova sincronização.

Para inserir apenas um número, utilize **Obtenha as últimas medições noturnas** no recurso "Atalhos" da Apple e selecione uma unidade de medida, como **Tempo de terapia em minutos**.

<a name="sleep-stages"></a>

## Fases do sono

<img src="Images/stages.png" width="384" alt="Neste exemplo, uma interrupção na terapia coincide com o período em que o usuário está acordado entre dois períodos de sono profundo (Core sleep).">

1. Abra o aplicativo **Noite** e selecione uma data que contenha dados de sono no Apple Health.
2. Toque em **Fases do sono** e permita o acesso de leitura aos dados do sono, caso seja solicitado. Se você ocultou o cartão, abra **Noite → … → Personalizar noite** e exiba-o novamente.
3. Se o item **Origem** aparecer, selecione o aplicativo ou dispositivo que você deseja comparar. Procure a linha **Terapia** ao lado dos estágios do sono.

A linha de terapia precisa registrar os horários de início e fim. Apenas o total diário não mostra quando a máscara foi utilizada. Se nenhuma fase aparecer, verifique a data e o acesso ao sono nas configurações de Saúde neste dispositivo. [Sincronização próxima](Devices.md#sync-iphone--ipad) mantém amostras do Apple Health no dispositivo original.

## Meta semanal

**Histórico → Meta semanal** Escolha a duração e o número de noites para os sete dias que terminam na data selecionada. Noites ausentes, parciais, estimadas ou sobrepostas ficam indeterminadas. A pontuação e a meta do PDF não mudam.

<a name="missing-night"></a>

## Noite faltante

Em **Ajustes → Notificações → Relatório perdido**, escolha um horário que seja após o horário em que você normalmente acorda. Toque no lembrete para verificar a conexão. A verificação utiliza a data de ontem e atualiza a próxima semana de lembretes quando você abre o aplicativo.

Se faltar um relatório, compare **Última verificação** e **Última noite salva** no aparelho esperado. Toque em **Verificar novamente** para tentar de novo.

<img src="Images/missing.png" width="384" alt="O último contato foi hoje, mas a última sincronização foi ontem. Verifique a opção &quot;Visualizar últimos 14 dias&quot; na tela do AirSense.">

1. Se você utiliza mais de uma máquina, escolha **Ajustes → Aparelhos → Mostrar noites de → Todos os aparelhos**. Verifique as datas próximas à data que você esperava. Um relatório noturno pode conter a data em que você foi para a cama.
2. Para o AirSense 11, abra **Ajustes → Conexão e atividade**. Compare **Último contato** com **Última sincronização**. Apenas o contato recente não significa que um novo relatório foi salvo. Procure por **AirSense noites salvas** em **Atividade recente**.
3. Com a máquina inativa e próxima, abra **Ajustes → Aparelhos → AirSense 11**. Reconecte, se necessário, toque em **Ler os últimos 14 dias**, revise as datas e toque em **Salvar noites**.
4. Se a função "noite" está ativa no seu iPhone, mas não no iPad, abra ambos os aplicativos próximos um do outro e toque em **Sincronizar agora** em **Ajustes → Sincronização iPhone & iPad**. Mantenha a máquina conectada ao iPhone.

Para outros aparelhos, [verifique o método de importação](Machines.md#getting-data-in). Se a noite ainda não foi registrada, [Enviar comentários](Privacy.md#help-and-feedback) com o que você tentou. Não inclua informações pessoais e resultados do sono. Revise qualquer registro antes de enviá-lo. Para receber uma resposta por e-mail, ative **Gostaria de uma resposta por e-mail** e envie uma mensagem apenas com texto.

<a name="appointment-report"></a>

## Relatório de consulta

<img src="Images/appointment.png" width="384" alt="Selecione &quot;30d&quot; e defina a data de término. Toque em &quot;Relatório&quot; e, em seguida, em &quot;Compartilhar PDF&quot;.">

1. Se você possui vários aparelhos, abra **Ajustes → Aparelhos**. Escolha um aparelho ou **Todos os aparelhos** para visualizar um histórico combinado.
2. Abra **Histórico**, selecione **30d** e toque em **Fim** para escolher a última data.
3. Além de **Noites registradas**, toque em **relatório**. Verifique **De**, **Através de** e o número de noites registradas. Um período de 30 dias pode incluir intervalos.
4. Toque em **Compartilhar PDF** e escolha **Salvar em arquivos** ou um destinatário confiável.

A primeira página exibe médias, gráficos de uso e de eventos. As páginas seguintes mostram dados de datas específicas, com um asterisco ao lado das noites parciais. O arquivo PDF contém informações pessoais. É um resumo independente. Se você precisar de um relatório oficial de conformidade, verifique o que o destinatário aceita.

**Histórico → Relatório → Combinar todos os aparelhos no PDF** Inclui os nomes de todos os aparelhos, uso e datas sem registro. Se os horários se sobrepõem ou estão ausentes, vale o registro mais longo. Um registro ausente é diferente de um zero registrado.

<a name="backup-and-restore"></a>

## Cópia de segurança e restauração

<img src="Images/backup.png" width="384" alt="Faça backup do relatório selecionado · Salve em formato JSON nos arquivos. Restaure importando do arquivo. Mantenha o arquivo em particular.">

1. Se você possui vários aparelhos, selecione um deles em **Ajustes → Aparelhos**. Faça um backup de cada aparelho separadamente para que você mantenha as leituras originais para datas sobrepostas.
2. Abra o arquivo **Ajustes → Relatórios e arquivos → Exportar e compartilhar → Relatório selecionado · JSON**. Escolha **Salvar em arquivos** e um local privado sob seu controle. Repita o processo para cada dispositivo, utilizando nomes de arquivo diferentes.
3. No novo dispositivo, selecione **Importar de Arquivos**. Verifique as datas e o dispositivo de destino. Se você vir **Enviar esta noite para minha casa inteligente**, desative-o para manter a restauração privada. Toque em **Salvar noites** para cada arquivo.
4. Compare as datas mais antigas e as mais recentes do dispositivo antigo antes de excluir qualquer coisa. Configure as conexões, lembretes e compartilhamento separadamente no novo dispositivo.

Mantenha esses arquivos em particular. As exportações não são criptografadas. Um arquivo CSV contém os totais diários e um arquivo PDF é para leitura. Utilize JSON para restaurar relatórios detalhados.

---

<p align="center">
  <a href="../../../Guides/Daily.md">English</a>&nbsp; <a href="../../bg/Guides/Daily.md">Български</a>&nbsp; <a href="../../de/Guides/Daily.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Daily.md">Español</a>&nbsp; <a href="../../fr/Guides/Daily.md">Français</a>&nbsp; <a href="../../it/Guides/Daily.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Daily.md">日本語</a><br>
  <a href="../../ko/Guides/Daily.md">한국어</a>&nbsp; <strong>Português&nbsp;(Brasil)</strong>&nbsp; <a href="../../ru/Guides/Daily.md">Русский</a>&nbsp; <a href="../../fi/Guides/Daily.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Daily.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Daily.md">简体中文</a>
</p>
