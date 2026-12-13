// executar.js — roda o núcleo Elm (compilado para build/main.js) no Node.
//
// O programa Elm é um Platform.worker headless: recebe os argumentos
// da linha de comando como flags e responde pela porta `saida` com
// { texto, codigo, erro }. Aqui a gente só imprime e sai com o código.
'use strict';
const path = require('path');
const { Elm } = require(path.join(__dirname, '..', 'build', 'main.js'));

const app = Elm.Main.init({ flags: process.argv.slice(2) });

app.ports.saida.subscribe((resposta) => {
  if (resposta.erro) {
    process.stderr.write(resposta.texto);
  } else {
    process.stdout.write(resposta.texto);
  }
  process.exit(resposta.codigo || 0);
});
