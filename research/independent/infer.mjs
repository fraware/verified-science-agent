// Fixed binary decisions. The input file contains neither labels nor source file names.
import { readFileSync, appendFileSync, writeFileSync } from 'node:fs';
import { createReadStream } from 'node:fs';
import { createHash } from 'node:crypto';
import { getLlama, LlamaCompletion } from 'node-llama-cpp';

const [weights, input, out] = process.argv.slice(2);
async function sha(path) {
    const hash = createHash('sha256');
    for await (const chunk of createReadStream(path)) hash.update(chunk);
    return hash.digest('hex');
}
const modelHash = await sha(weights);
const inputHash = await sha(input);
const cases = JSON.parse(readFileSync(input,'utf8'));
if (cases.length !== 32) throw Error('Expected 32 pairs');
const llama = await getLlama({gpu:false});
const model = await llama.loadModel({modelPath:weights});
const ctx = await model.createContext({contextSize:4096, threads:4});
const grammar = await llama.createGrammar({grammar:'root ::= "A" | "B"'});
const seq = ctx.getSequence();
const decoder = new LlamaCompletion({contextSequence:seq});
writeFileSync(out, JSON.stringify({modelHash,inputHash})+'\n',{flag:'wx'});
// A fresh context per request allows interrupted runs to resume by row number.
let row=0;
const start = Number(process.argv[5]||0);
for (const item of cases) {
    for (const positive of ['A','B']) {
        if(row++ < start) continue;
        const choices = positive === 'A' ? 'A = supported, B = refuted' : 'A = refuted, B = supported';
        const votes = [];
        for (const table of [...item.tables,'[withheld]']) {
            const prompt = '<|im_start|>system\nJudge the scientific claim using the table. Give one letter only.<|im_end|>\n' +
                '<|im_start|>user\nClaim: '+item.claim+'\nTable:\n'+table+'\n'+choices+'.<|im_end|>\n' +
                '<|im_start|>assistant\n<think>\n\n</think>\n\n';
            const tokens = model.tokenize(prompt,true);
            if(tokens.length>=4095) throw Error('Prompt would be truncated');
            await seq.clearHistory();
            const vote = await decoder.generateCompletion(tokens, {
                grammar,temperature:0,seed:42,maxTokens:1,repeatPenalty:false,disableContextShift:true
            });
            if (!['A','B'].includes(vote)) throw Error('Unscored response');
            votes.push(vote);
        }
        appendFileSync(out,JSON.stringify({id:item.id,paper:item.paper,positive,votes,hashes:item.hashes})+'\n');
    }
}
await llama.dispose();
