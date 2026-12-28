// Copies public/ to dist/ and writes dist/config.js from Vercel's environment variables.
const fs=require('fs'),path=require('path');
fs.rmSync('dist',{recursive:true,force:true});
fs.cpSync('public','dist',{recursive:true});
const url=process.env.SUPABASE_URL||'',key=process.env.SUPABASE_ANON_KEY||'';
fs.writeFileSync(path.join('dist','config.js'),'window.ISS_CONFIG='+JSON.stringify({url,key})+';\n');
console.log('Built dist/'+(url&&key?'':' (Supabase settings missing)'));
