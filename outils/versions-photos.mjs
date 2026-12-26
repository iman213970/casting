// Lancé tout seul par Cloudflare à chaque mise en ligne (« build » dans wrangler.jsonc) : rien à faire à la main.
// Écrit img-v.json : 4 caractères par carte, dans l'ordre des numéros, tirés du contenu de img/N.webp.
// Quand une photo est remplacée, ses 4 caractères changent, donc son adresse aussi (img/79.webp?v=ab12) :
// la nouvelle photo apparaît tout de suite, et les autres restent gardées par le navigateur.
import {createHash} from 'node:crypto';
import {readdirSync,readFileSync,writeFileSync} from 'node:fs';
const root=new URL('../',import.meta.url),v=[];
for(const f of readdirSync(new URL('img/',root))){const m=/^(\d+)\.webp$/.exec(f);
 if(m)v[m[1]-1]=createHash('sha1').update(readFileSync(new URL('img/'+f,root))).digest('base64url').slice(0,4)}
writeFileSync(new URL('img-v.json',root),JSON.stringify(Array.from(v,x=>x||'----').join('')));
console.log(`img-v.json : ${v.filter(Boolean).length} photos`);
