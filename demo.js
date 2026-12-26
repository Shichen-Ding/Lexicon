const prompts = [
  {term: 'take off', type: 'phrasal verb', sentence: ['Her career ', 'took off', ' after the exhibition.'],
   meanings: ['To leave the ground', 'To become successful quickly'], answer: 1, hint: 'Think about her career.', note: 'The exhibition helped her succeed.'},
  {term: 'draft', type: 'noun', sentence: ['I sent my first ', 'draft', ' to my tutor.'],
   meanings: ['An early version of a text', 'A current of cool air'], answer: 0, hint: 'What could a tutor read?', note: 'The tutor can suggest edits.'},
  {term: 'run', type: 'verb', sentence: ['My neighbours ', 'run', ' a small bookshop.'],
   meanings: ['To move quickly on foot', 'To manage a business'], answer: 1, hint: 'Think about the shop.', note: 'They manage the bookshop.'}
];
const el = id => document.getElementById(id);
let index = 0;
function render() {
  const p = prompts[index];
  el('count').textContent = '0' + (index + 1) + ' / 03';
  el('term').textContent = p.term;
  el('type').textContent = p.type;
  const mark = document.createElement('mark');
  mark.textContent = p.sentence[1];
  el('sentence').replaceChildren('“' + p.sentence[0], mark, p.sentence[2] + '”');
  el('next').hidden = true;
  el('next').textContent = index === prompts.length - 1 ? 'Again ↻' : 'Next →';
  el('result').textContent = '';
  el('choices').replaceChildren();
  p.meanings.forEach((meaning, i) => {
    const button = document.createElement('button');
    button.textContent = meaning;
    button.dataset.key = i ? 'B' : 'A';
    button.onclick = () => {
      if (i !== p.answer) {
        el('result').textContent = p.hint + ' Try again.';
        button.dataset.key = '×';
        return;
      }
      button.dataset.key = '✓';
      button.className = 'correct';
      el('result').textContent = 'Yes! ' + p.note;
      el('next').hidden = false;
      el('next').focus({preventScroll: true});
      for (const choice of el('choices').children) choice.disabled = true;
    };
    el('choices').append(button);
  });
  el('exercise').hidden = false;
}
el('next').onclick = () => {
  index = (index + 1) % prompts.length;
  render();
  el('demo').focus({preventScroll: true});
};
render();
