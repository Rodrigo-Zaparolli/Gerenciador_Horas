'use strict';
// One isolated, deterministic fixture powers all four tabs. No real identities.
window.createAdminDemo = function(){
 const users=[['u1','Alex Martins','AM','Administrador',true],['u2','Beatriz Santos','BS','Consultor',true],['u3','Caio Almeida','CA','Consultor',true],['u4','Diana Ferreira','DF','Gestor',true],['u5','Eduardo Lima','EL','Consultor',true],['u6','Fernanda Costa','FC','Consultor',true],['u7','Gabriel Rocha','GR','Consultor',false],['u8','Helena Nunes','HN','Consultor',true]].map(([id,name,initials,role,enabled],i)=>({id,name,initials,role,enabled,email:`usuario.${i+1}@example.invalid`,created:'2026-10-'+String(10+i).padStart(2,'0'),beta:id==='u1',edesk:true,permissions:{projects:'edit',hours:'edit',comments:'edit',spreadsheets:'edit',emails:'edit',metrics:'read',formats:'read',orientations:'read',completed:'read',checklists:'edit',requests:'edit',edesk:'edit'}}));
 const definitions=[['access','Autenticação','Acessou o sistema','Entrada na aplicação demonstrativa.'],['project_create','Projetos','Projeto criado','Projeto DEMO-0258 cadastrado.'],['project_edit','Projetos','Projeto atualizado','Datas do projeto DEMO-0258 ajustadas.'],['hours','Lançamento de horas','Horas registradas','Apontamento de 02:30 no projeto DEMO-0258.'],['task','Tarefas','Tarefa concluída','Conferência do projeto concluída.'],['report','Relatórios','Relatório gerado','Relatório do período preparado em PDF.'],['edesk','Integração E-Desk','Integração concluída','Confirmação de operação demonstrativa.'],['model','Cadastro de trabalhos','Modelo consultado','Consulta ao modelo de implantação.'],['metric','Métricas','Indicadores consultados','Consulta ao desempenho mensal.'],['comment','Comentários','Comentário enviado','Confirmação de envio demonstrativa.'],['sheet','Planilhas','Planilha atualizada','Ajuste de cronograma demonstrativo salvo.'],['orientation','Orientações','Orientação consultada','Consulta aos procedimentos do projeto.'],['email','E-mails','E-mail preparado','Rascunho preparado; não confirma envio.'],['check','Check List','Checklist atualizado','Tarefa do checklist demonstrativo ajustada.'],['request','Solicitações','Solicitação consultada','Consulta à solicitação DEMO-0258.'],['complete','Projetos finalizados','Projeto finalizado','Projeto DEMO-0241 finalizado.']];
 const events=[],sessions=[]; let seq=1;
 for(let day=0;day<35;day++){
  const date=new Date(Date.UTC(2026,11,2-day)).toISOString().slice(0,10);
  const count=day===0?4:day%6===0?2:day%3+3;
  for(let n=0;n<count;n++){
   const user=users[(n+day)%6];const minutes=18+((day*17+n*29)%150);
   sessions.push({uid:user.id,date,minutes});
   for(let k=0;k<2+(day+n)%3;k++){
    const def=definitions[(day*3+n*5+k)%definitions.length];
    events.push({id:'ev'+seq++,uid:user.id,date,time:`${String(9+n).padStart(2,'0')}:${String((k*13+day)%60).padStart(2,'0')}`,kind:def[0],module:def[1],title:def[2],description:def[3],result:def[0]==='edesk'&&day===3?'failed':'success',hours:def[0]==='hours'?2.5:0});
   }
  }
 }
 const dimensions=['overall','ease','design','performance','features','stability','trust'];
 const makeScores=a=>Object.fromEntries(dimensions.map((key,i)=>[key,a[i]]));
 const ratingRows=[['u2',[5,5,5,4,5,4,5],'O acompanhamento de horas ficou mais claro. As planilhas podem abrir mais rápido.','2026-12-02'],['u3',[4,4,5,3,4,4,4],'Gostei dos filtros e do novo espaço dos comentários.','2026-12-01'],['u4',[5,5,5,4,5,5,5],'A visão por projeto ajuda bastante no acompanhamento da equipe.','2026-11-30'],['u5',[4,4,4,3,4,4,4],'Seria útil exportar os apontamentos por período.','2026-11-28'],['u6',[3,4,4,2,4,3,3],'Algumas consultas às planilhas ainda são demoradas.','2026-11-25']];
 const ratings=ratingRows.map(([uid,notes,comment,date],i)=>({uid,scores:makeScores(notes),comment,date,version:i<3?'demo-3.0':'demo-2.0',revision:2}));
 const histories={};ratings.forEach((r,i)=>{histories[r.uid]=[{...structuredClone(r),scores:makeScores([3+i%2,4,4,3,4,3,4]),date:'2026-11-'+String(10+i).padStart(2,'0'),version:'demo-2.0',revision:1},structuredClone(r)];});
 const feedbacks=[
 {id:'f1',uid:'u5',category:'suggestion',title:'Exportar apontamentos em Excel por período',description:'Permitir selecionar um período e exportar as horas com cliente, etapa e cobrança.',priority:'medium',status:'reviewing',date:'2026-12-01',replies:[],notes:'Avaliar compatibilidade com os filtros existentes.'},
 {id:'f2',uid:'u6',category:'performance',title:'Reduzir o tempo de leitura das planilhas',description:'A abertura das planilhas maiores demora. Seria interessante aproveitar o espelho já carregado.',priority:'high',status:'developing',date:'2026-11-30',replies:[{date:'2026-12-01',text:'Estamos avaliando o carregamento incremental nesta demonstração.'}],notes:'Exemplo de observação interna; não enviada ao usuário.'},
 {id:'f3',uid:'u3',category:'visual',title:'Melhorar a identificação dos campos editáveis',description:'Destacar os campos que podem ser ajustados diretamente na tabela do cronograma.',priority:'medium',status:'planned',date:'2026-11-29',replies:[],notes:''},
 {id:'f4',uid:'u2',category:'feature',title:'Comparar indicadores entre períodos',description:'Poder comparar o mês atual e o anterior com os mesmos filtros.',priority:'low',status:'received',date:'2026-12-02',replies:[],notes:''},
 {id:'f5',uid:'u4',category:'bug',title:'Conferir a atualização dos alertas de comentário',description:'Verificar se o alerta desaparece assim que o envio é confirmado.',priority:'high',status:'testing',date:'2026-11-28',replies:[{date:'2026-11-29',text:'Correção demonstrativa em validação.'}],notes:''},
 {id:'f6',uid:'u2',category:'praise',title:'Novo espaço do comentário ficou melhor',description:'O editor com mais espaço facilitou a revisão dos textos.',priority:'low',status:'implemented',date:'2026-11-26',replies:[{date:'2026-11-27',text:'Obrigado pela contribuição!'}],notes:''}
 ];
 feedbacks.forEach(f=>f.history=[{date:f.date,text:'Feedback recebido.'}]);
 return {schema:3,users,events,sessions,ratings,histories,feedbacks,notifications:[{text:'Nova avaliação recebida de Beatriz Santos.',date:'2026-12-02',read:false},{text:'Nova sugestão de comparação de períodos.',date:'2026-12-02',read:false}],theme:'dark'};
};
