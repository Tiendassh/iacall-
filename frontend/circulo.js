(() => {
  const cfg = window.CIRCULO_CONFIG || {};
  const $ = (id) => document.getElementById(id);
  const views = ["auth-view","pending-view","profile-view","app-view"];
  let supa, user, myProfile, activeConnection = null, messageChannel = null, authMode = "login";
  const names = {woman:"Mujer",man:"Hombre",nonbinary:"No binario",other:"Otra identidad"};
  const toast = (msg) => { $("toast").textContent=msg; $("toast").classList.add("show"); setTimeout(()=>$("toast").classList.remove("show"),3200); };
  const show = (id) => views.forEach(v=>$(v).classList.toggle("hidden",v!==id));
  const node = (tag,cls,txt) => {const n=document.createElement(tag);if(cls)n.className=cls;if(txt!==undefined)n.textContent=txt;return n;};
  const initials = (s) => (s||"C").trim().slice(0,1).toUpperCase();
  const fail = (e) => { console.error(e); toast(e?.message || "No se pudo completar la operación."); };
  if (!window.supabase || !cfg.url || !cfg.publishableKey) {
    show("auth-view"); $("auth-hint").textContent="Falta configurar el proyecto Supabase de CÍRCULO. Esta versión no usa datos ficticios.";
    $("auth-submit").disabled=true; return;
  }
  supa = window.supabase.createClient(cfg.url,cfg.publishableKey);
  document.querySelectorAll("[data-auth]").forEach(b=>b.addEventListener("click",()=>{
    authMode=b.dataset.auth;
    document.querySelectorAll("[data-auth]").forEach(x=>x.classList.toggle("selected",x===b));
    $("age-check-wrap").classList.toggle("hidden",authMode!=="signup");
    $("auth-submit").textContent=authMode==="signup"?"Crear cuenta":"Entrar";
    $("auth-hint").textContent=authMode==="signup"?"Te enviaremos un correo para confirmar la cuenta.":"Ingresá con tu correo y contraseña.";
  }));
  $("auth-form").addEventListener("submit",async e=>{
    e.preventDefault(); $("auth-submit").disabled=true;
    try {
      const email=$("auth-email").value.trim(),password=$("auth-password").value;
      if(authMode==="signup"){
        if(!$("age-check").checked) throw new Error("Necesitás confirmar que tenés 18 años o más.");
        const {data,error}=await supa.auth.signUp({email,password,options:{emailRedirectTo:location.origin}});
        if(error)throw error;
        if(!data.session){toast("Cuenta creada. Revisá tu correo y confirmá el registro antes de ingresar.");return;}
        user=data.user; await routeUser();
      } else {
        const {error}=await supa.auth.signInWithPassword({email,password}); if(error)throw error;
      }
    } catch(err){fail(err);} finally{$("auth-submit").disabled=false;}
  });
  $("logout").onclick=async()=>{if(messageChannel)await supa.removeChannel(messageChannel);await supa.auth.signOut();user=null;myProfile=null;show("auth-view");$("logout").classList.add("hidden");};
  $("pending-refresh").onclick=routeUser;
  $("edit-profile-pending").onclick=()=>{show("profile-view");fillProfileForm();};
  $("profile-form").addEventListener("submit",saveProfile);
  $("filters").addEventListener("submit",async e=>{e.preventDefault();await savePreferences();await discover();});
  document.querySelectorAll("[data-panel]").forEach(b=>b.addEventListener("click",()=>openPanel(b.dataset.panel)));
  $("message-form").addEventListener("submit",sendMessage);
  $("pending-count").textContent="0";

  async function routeUser(){
    const {data:{session}}=await supa.auth.getSession(); user=session?.user;
    if(!user){show("auth-view");$("logout").classList.add("hidden");return;}
    $("logout").classList.remove("hidden");$("session-label").textContent="CUENTA AUTENTICADA";
    const {data,error}=await supa.from("profiles").select("*").eq("id",user.id).maybeSingle();
    if(error)throw error; myProfile=data;
    if(!myProfile){show("profile-view");fillProfileForm();return;}
    if(myProfile.moderation_status!=="active"||!myProfile.age_verified_at){show("pending-view");return;}
    show("app-view");await loadPreferences();await discover();await loadConnections();await renderMyProfile();
  }
  async function fillProfileForm(){
    if(!myProfile)return;
    $("display-name").value=myProfile.display_name||"";$("age").value=myProfile.age||"";
    $("gender").value=myProfile.gender||"woman";$("city").value=myProfile.city||"";$("bio").value=myProfile.bio||"";
    document.querySelectorAll('input[name="seeking"]').forEach(x=>x.checked=(myProfile.seeking_genders||[]).includes(x.value));
    $("profile-age-check").checked=!!myProfile.adult_attested_at;
  }
  async function saveProfile(e){
    e.preventDefault();
    try{
      if(!$("profile-age-check").checked)throw new Error("Confirmá que sos mayor de 18 años.");
      const seeking=[...document.querySelectorAll('input[name="seeking"]:checked')].map(x=>x.value);
      if(!seeking.length)throw new Error("Elegí al menos una preferencia.");
      const payload={id:user.id,display_name:$("display-name").value.trim(),age:Number($("age").value),gender:$("gender").value,seeking_genders:seeking,city:$("city").value.trim(),bio:$("bio").value.trim(),adult_attested_at:myProfile?.adult_attested_at||new Date().toISOString()};
      const saveResult=myProfile?await supa.from("profiles").update(payload).eq("id",user.id):await supa.from("profiles").insert(payload);if(saveResult.error)throw saveResult.error;
      const file=$("avatar").files[0];
      if(file){if(file.size>5*1024*1024)throw new Error("La foto supera el límite de 5 MB.");if(!["image/jpeg","image/png","image/webp"].includes(file.type))throw new Error("Formato de foto no permitido.");
        const ext=file.type==="image/png"?"png":file.type==="image/webp"?"webp":"jpg",path=user.id+"/avatar."+ext;
        const up=await supa.storage.from("profile-avatars").upload(path,file,{upsert:true,contentType:file.type});if(up.error)throw up.error;
        const av=await supa.from("profiles").update({avatar_path:path}).eq("id",user.id);if(av.error)throw av.error;
      }
      const {data,error:readErr}=await supa.from("profiles").select("*").eq("id",user.id).single();if(readErr)throw readErr;myProfile=data;
      toast("Perfil guardado. Queda pendiente de revisión de edad y aprobación.");show("pending-view");
    }catch(err){fail(err);}
  }
  async function loadPreferences(){
    const {data,error}=await supa.from("preferences").select("*").eq("user_id",user.id).maybeSingle();if(error)throw error;
    const p=data||{genders:["woman"],min_age:18,max_age:99,city:""};
    $("filter-gender").value=p.genders?.[0]||"woman";$("min-age").value=p.min_age;$("max-age").value=p.max_age;$("filter-city").value=p.city||"";
  }
  async function savePreferences(){
    const min=Number($("min-age").value),max=Number($("max-age").value);if(min<18||max>99||min>max)throw new Error("Revisá el rango de edad.");
    const {error}=await supa.from("preferences").upsert({user_id:user.id,genders:[$("filter-gender").value],min_age:min,max_age:max,city:$("filter-city").value.trim()},{onConflict:"user_id"});if(error)throw error;
  }
  async function signedAvatar(path){
    if(!path)return null;const {data,error}=await supa.storage.from("profile-avatars").createSignedUrl(path,1800);return error?null:data?.signedUrl;
  }
  async function existingIds(){
    const {data,error}=await supa.from("connections").select("user_a,user_b,status").or("user_a.eq."+user.id+",user_b.eq."+user.id);if(error)throw error;
    const ids=new Set();(data||[]).forEach(c=>ids.add(c.user_a===user.id?c.user_b:c.user_a));
    const {data:blocks,error:be}=await supa.from("blocks").select("blocker_id,blocked_id");if(be)throw be;
    (blocks||[]).forEach(b=>ids.add(b.blocker_id===user.id?b.blocked_id:b.blocker_id));return ids;
  }
  async function discover(){
    const grid=$("profiles-grid");grid.replaceChildren(node("div","empty","Buscando perfiles compatibles…"));
    try{
      const min=Number($("min-age").value)||18,max=Number($("max-age").value)||99,gender=$("filter-gender").value,city=$("filter-city").value.trim();
      let q=supa.from("profiles").select("id,display_name,age,gender,seeking_genders,city,bio,avatar_path").eq("moderation_status","active").not("age_verified_at","is",null).eq("gender",gender).gte("age",min).lte("age",max).neq("id",user.id).limit(60);
      if(city)q=q.ilike("city","%"+city+"%");
      const [{data,error},excluded]=await Promise.all([q,existingIds()]);if(error)throw error;
      const mutual=(data||[]).filter(p=>!excluded.has(p.id)&&(p.seeking_genders||[]).includes(myProfile.gender)&&(myProfile.seeking_genders||[]).includes(p.gender));
      grid.replaceChildren();
      if(!mutual.length){grid.append(node("div","empty","Todavía no hay perfiles aprobados que coincidan con estas condiciones. Probá ampliar el rango o la ciudad."));return;}
      for(const p of mutual)grid.append(await profileCard(p));
    }catch(err){grid.replaceChildren(node("div","empty","No se pudieron cargar los perfiles: "+(err.message||"error"))); }
  }
  async function profileCard(p){
    const card=node("article","profile-card"),photo=node("div","profile-photo"),url=await signedAvatar(p.avatar_path);
    if(url){const img=node("img");img.src=url;img.alt="Foto de "+p.display_name;photo.append(img);}else photo.textContent=initials(p.display_name);
    const body=node("div","profile-body"),title=node("div","profile-title");title.append(node("h3","",p.display_name),node("span","",p.age+" años"));
    body.append(title,node("div","profile-meta",[p.city,names[p.gender]].filter(Boolean).join(" · ")),node("p","profile-bio",p.bio||"Todavía no agregó una presentación."));
    const actions=node("div","profile-actions"),send=node("button","primary","Conectar");send.onclick=()=>requestConnection(p.id,send);
    const report=node("button","secondary danger","Denunciar");report.onclick=()=>reportUser(p.id);
    actions.append(send,report);body.append(actions);card.append(photo,body);return card;
  }
  async function requestConnection(target,button){
    button.disabled=true;
    try{const [a,b]=[user.id,target].sort();const {error}=await supa.from("connections").insert({user_a:a,user_b:b,requested_by:user.id});if(error)throw error;button.textContent="Invitación enviada";toast("Invitación enviada. La otra persona debe aceptarla.");await loadConnections();}
    catch(err){button.disabled=false;fail(err);}
  }
  async function loadConnections(){
    const {data,error}=await supa.from("connections").select("*").or("user_a.eq."+user.id+",user_b.eq."+user.id).order("created_at",{ascending:false});if(error)throw error;
    $("pending-count").textContent=(data||[]).filter(c=>c.status==="pending"&&c.requested_by!==user.id).length;
    const list=$("connections-list"),chats=$("chat-list");list.replaceChildren();chats.replaceChildren();
    if(!data?.length)list.append(node("div","empty","Todavía no tenés invitaciones ni conexiones. Explorá perfiles para empezar."));
    for(const c of data||[]){
      const other=c.user_a===user.id?c.user_b:c.user_a;
      const {data:p}=await supa.from("profiles").select("id,display_name,age,city,avatar_path").eq("id",other).maybeSingle();
      if(!p)continue;
      const row=node("div","connection-row"),av=node("div","mini-avatar",initials(p.display_name)),info=node("div","connection-info");
      const url=await signedAvatar(p.avatar_path);if(url){const img=node("img");img.src=url;img.alt="";av.replaceChildren(img);}
      info.append(node("b","",p.display_name),node("small","",p.age+" años · "+(p.city||"Ciudad no indicada")+" · "+(c.status==="accepted"?"Conectados":c.requested_by===user.id?"Invitación enviada":"Te invitó")));
      const acts=node("div","connection-actions");
      if(c.status==="pending"&&c.requested_by!==user.id){
        const yes=node("button","primary","Aceptar");yes.onclick=()=>respondConnection(c.id,"accepted");
        const no=node("button","secondary","Ahora no");no.onclick=()=>respondConnection(c.id,"declined");acts.append(yes,no);
      }else if(c.status==="accepted"){
        const open=node("button","primary","Abrir chat");open.onclick=()=>{openPanel("chat");openChat(c,p);};acts.append(open);
        const block=node("button","secondary danger","Bloquear");block.onclick=()=>blockUser(other,c.id);acts.append(block);
      }else acts.append(node("span","hint",c.status==="declined"?"No aceptada":"Esperando respuesta"));
      row.append(av,info,acts);list.append(row);
      if(c.status==="accepted"){const b=node("button",activeConnection?.id===c.id?"active":"",p.display_name+" · "+(p.city||""));b.onclick=()=>openChat(c,p);chats.append(b);}
    }
    if(!chats.children.length)chats.append(node("div","empty","No hay conversaciones habilitadas todavía."));
  }
  async function respondConnection(id,status){
    const {error}=await supa.from("connections").update({status}).eq("id",id);if(error){fail(error);return;}toast(status==="accepted"?"Conexión aceptada. Ya pueden conversar.":"Invitación rechazada.");await loadConnections();await discover();
  }
  async function openChat(c,p){
    activeConnection=c;$("chat-title").textContent="Conversación con "+p.display_name;
    $("message-text").disabled=false;$("message-form").querySelector("button").disabled=false;
    [...$("chat-list").children].forEach(b=>b.classList.toggle("active",b.textContent.startsWith(p.display_name)));
    await loadMessages();
    if(messageChannel)await supa.removeChannel(messageChannel);
    messageChannel=supa.channel("circle-messages-"+c.id).on("postgres_changes",{event:"INSERT",schema:"public",table:"messages",filter:"connection_id=eq."+c.id},payload=>appendMessage(payload.new)).subscribe();
  }
  async function loadMessages(){
    const box=$("chat-messages");box.replaceChildren();
    const {data,error}=await supa.from("messages").select("id,sender_id,body,created_at").eq("connection_id",activeConnection.id).order("created_at",{ascending:true}).limit(200);
    if(error)throw error;if(!data?.length){box.append(node("div","empty","La conversación empieza cuando mandes el primer mensaje."));return;}data.forEach(appendMessage);
  }
  function appendMessage(m){
    const box=$("chat-messages");if(box.querySelector(".empty"))box.replaceChildren();
    const b=node("div","bubble"+(m.sender_id===user.id?" mine":""),m.body),time=node("small","",new Date(m.created_at).toLocaleString("es-AR",{hour:"2-digit",minute:"2-digit",day:"2-digit",month:"short"}));b.append(time);box.append(b);box.scrollTop=box.scrollHeight;
  }
  async function sendMessage(e){
    e.preventDefault();if(!activeConnection)return;const input=$("message-text"),body=input.value.trim();if(!body)return;
    const btn=$("message-form").querySelector("button");btn.disabled=true;
    try{const {error}=await supa.from("messages").insert({connection_id:activeConnection.id,sender_id:user.id,body});if(error)throw error;input.value="";}
    catch(err){fail(err);}finally{btn.disabled=false;input.focus();}
  }
  async function blockUser(other,connectionId){
    if(!confirm("¿Bloquear a esta persona? Se impedirá seguir leyendo y enviando mensajes."))return;
    const {error}=await supa.from("blocks").insert({blocker_id:user.id,blocked_id:other});if(error){fail(error);return;}
    toast("Persona bloqueada. El chat queda restringido.");if(activeConnection?.id===connectionId){activeConnection=null;if(messageChannel)await supa.removeChannel(messageChannel);$("chat-messages").replaceChildren(node("div","empty","Esta conversación está bloqueada."));}
    await loadConnections();await discover();
  }
  async function reportUser(other){
    const reason=prompt("Contanos brevemente qué querés reportar (mínimo 8 caracteres):");if(!reason||reason.trim().length<8)return;
    const {error}=await supa.from("reports").insert({reporter_id:user.id,reported_user_id:other,reason:reason.trim()});if(error)fail(error);else toast("Reporte enviado al equipo de moderación.");
  }
  async function renderMyProfile(){
    const box=$("myprofile-card");box.replaceChildren();
    const p=myProfile;box.append(node("h3","",p.display_name+" · "+p.age),node("p","hint",names[p.gender]+" · "+(p.city||"Ciudad no indicada")),node("p","",p.bio||"Sin presentación"));
    const pref=node("p","hint","Buscás: "+(p.seeking_genders||[]).map(x=>names[x]).join(", "));box.append(pref,node("p","hint","Estado: perfil aprobado para la beta."));
    const edit=node("button","secondary","Editar presentación");edit.onclick=()=>{show("profile-view");fillProfileForm();};box.append(edit);
  }
  function openPanel(name){
    document.querySelectorAll("[data-panel]").forEach(b=>b.classList.toggle("active",b.dataset.panel===name));
    document.querySelectorAll(".panel").forEach(p=>p.classList.toggle("active",p.id==="panel-"+name));
    if(name==="connections")loadConnections().catch(fail);if(name==="discover")discover();if(name==="myprofile")renderMyProfile();
  }
  supa.auth.onAuthStateChange((event,session)=>{if(event==="SIGNED_IN"&&session?.user){user=session.user;setTimeout(()=>routeUser().catch(fail),0);}if(event==="SIGNED_OUT"){user=null;show("auth-view");}});
  routeUser().catch(fail);
})();