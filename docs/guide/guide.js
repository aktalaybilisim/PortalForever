// The Portal Forever guide. The page gives its texts in G (docs/index.html in English, docs/tr/index.html in Turkish);
// this file draws the sample sale, the flow and the table of clicks from them.
{
const $ = id => document.getElementById(id);
const pic = name => `${G.base}guide/img/${name}.jpg`;

// --- one customer, step by step. who = cus (customer), adn (addon), you; go = the bar waits for your key
let at = 0;
const draw = () => {
	const s = G.sale[at];
	$('chat').replaceChildren(...G.sale.slice(0, at + 1).flatMap(x => x.chat || []).map(([kind, line]) => {
		const d = document.createElement('div');
		d.className = kind;
		d.textContent = line;
		return d;
	}));
	$('chat').scrollTop = 1e5;
	$('now').innerHTML = `<b class="${s.who}">${s.head}</b><p>${s.text}</p>`;
	$('bar').classList.toggle('go', !!s.go);
	$('ico').src = pic(s.icon || 'logo');
	$('ttl').textContent = s.bar;
	$('sta').textContent = s.go ? G.ready : s.status;
	$('money').textContent = s.money || '0s';
	$('key').disabled = !s.go;
	$('prog').style.width = at / (G.sale.length - 1) * 100 + '%';
	$('prev').disabled = !at;
	$('next').textContent = s.go ? G.press : s.next;
};
const forward = () => { at = (at + 1) % G.sale.length; draw(); };
$('next').onclick = forward;
$('key').onclick = forward;
$('prev').onclick = () => { at = Math.max(0, at - 1); draw(); };
draw();

// --- the flow: lane (1 customer, 2 addon, 3 you), title, text, what if it goes wrong
const flow = $('flow'), lanes = ['cus', 'adn', 'you'];
flow.innerHTML = '<svg aria-hidden="true"></svg>'
	+ G.lanes.map(([name, how], i) => `<div class="lane ${lanes[i] || 'bad'}" style="grid-column:${i + 1};grid-row:1">${name}<small>${how || '&nbsp;'}</small></div>`).join('')
	+ G.flow.map(([lane, head, text, wrong], i) =>
		`<div class="step ${lanes[lane - 1]}" data-who="${G.who[lane - 1]}" style="grid-column:${lane};grid-row:${i + 2}"><h3>${head}</h3><p>${text}</p></div>`
		+ (wrong ? `<div class="wrong" style="grid-row:${i + 2}">${wrong}</div>` : '')).join('');
const svg = flow.querySelector('svg'), steps = [...flow.querySelectorAll('.step')];
// The arrows follow the boxes: drawn again whenever the flow changes its size.
const wires = () => {
	if (innerWidth <= 860) { svg.innerHTML = ''; return; } // one column: the line at the side joins them
	const o = flow.getBoundingClientRect();
	let d = '<defs><marker id="arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" markerHeight="8" orient="auto"><path d="M0 0L10 5L0 10z" fill="currentColor"/></marker></defs>';
	for (let i = 0; i < steps.length - 1; i++) {
		const a = steps[i].getBoundingClientRect(), b = steps[i + 1].getBoundingClientRect();
		const ax = a.left + a.width / 2 - o.left, bx = b.left + b.width / 2 - o.left, top = b.top - o.top - 1;
		const path = Math.abs(ax - bx) < 4 ? `M${ax} ${a.bottom - o.top}V${top}`
			: `M${(bx > ax ? a.right : a.left) - o.left} ${a.top + a.height / 2 - o.top}H${bx}V${top}`;
		d += `<path d="${path}" fill="none" stroke="currentColor" stroke-width="2" marker-end="url(#arrow)"/>`;
	}
	svg.innerHTML = d;
};
new ResizeObserver(wires).observe(flow);
document.fonts?.ready.then(wires);

// --- what a click does: icon, place, left, right
$('clicks').innerHTML = G.clicks.map(([icon, place, left, right]) =>
	`<tr><td class="ic">${icon ? `<img src="${pic(icon)}" alt="">` : ''}</td><td>${place}</td><td>${left}</td><td>${right || ''}</td></tr>`).join('');

// --- on a phone each table row is a small list: every cell gets the name of its column
for (const cell of document.querySelectorAll('.stack td')) {
	cell.dataset.label = cell.closest('table').rows[0].cells[cell.cellIndex]?.textContent || '';
}
}
