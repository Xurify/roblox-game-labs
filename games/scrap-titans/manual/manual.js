// The manual reads fine without this file. It adds three things to play with: arms that lift off, the Mecha that comes
// apart, and the size chart you can drag yourself through.
(function () {
	"use strict";

	// ------------------------------------------------------------ a foe's big arm
	var pulls = Array.prototype.map.call(document.querySelectorAll(".pull"), function (button) {
		var foe = document.getElementById(button.dataset.for);
		var word = button.querySelector("em");
		var on = word.textContent;
		var held = false;
		function show(off) {
			foe.classList.toggle("off", off);
		}
		function toggle() {
			held = !held;
			show(held);
			button.setAttribute("aria-pressed", held);
			word.textContent = held ? "Put it back" : on;
		}
		button.addEventListener("click", toggle);
		var arm = foe.querySelector(".arm");
		arm.addEventListener("click", toggle);
		arm.addEventListener("pointerenter", function (e) {
			if (e.pointerType === "mouse") show(true);
		});
		foe.addEventListener("pointerleave", function () {
			show(held);
		});
		return { foe: foe, toggle: toggle };
	});
	// E works here as it does in the game, for the foe in the middle of the screen
	document.addEventListener("keydown", function (e) {
		if (e.key.toLowerCase() !== "e" || e.ctrlKey || e.metaKey || e.altKey || e.repeat) return;
		pulls.forEach(function (p) {
			var r = p.foe.getBoundingClientRect();
			var mid = innerHeight / 2;
			if (r.top < mid && r.bottom > mid) p.toggle();
		});
	});

	// ------------------------------------------------------------ taken apart
	var together = document.getElementById("together");
	var boom = document.querySelector(".boom");
	together.addEventListener("click", function () {
		var whole = boom.classList.toggle("whole");
		together.setAttribute("aria-pressed", whole);
		together.firstChild.textContent = whole ? "Take him apart" : "Put him together";
	});

	// ------------------------------------------------------------ the charge, with the times of the game
	var calm = matchMedia("(prefers-reduced-motion: reduce)").matches;
	var go = document.getElementById("charge");
	if (calm || !go.animate) go.hidden = true;
	go.addEventListener("click", function () {
		var WARN = 1100, RUN = 700, DIZZY = 2400, ALL = WARN + RUN + DIZZY;
		function move(id, frames) {
			document.getElementById(id).animate(frames, { duration: ALL, easing: "linear" });
		}
		go.disabled = true;
		move("cstrip", [{ opacity: 0 }, { opacity: 1, offset: 0.04 }, { opacity: 1, offset: (WARN + RUN) / ALL }, { opacity: 0, offset: (WARN + RUN + 200) / ALL }, { opacity: 0 }]);
		move("cyou", [{ transform: "translate(0px,-12.6px)" }, { transform: "translate(0px,-12.6px)", offset: 500 / ALL }, { transform: "none", offset: 870 / ALL }, { transform: "none" }]);
		move("cfoe", [{ transform: "none" }, { transform: "translate(-1.2px,0px)", offset: 300 / ALL }, { transform: "translate(-1.2px,0px)", offset: WARN / ALL }, { transform: "translate(62px,0px)", offset: (WARN + RUN) / ALL }, { transform: "translate(62px,0px)" }]);
		move("hand", [{ left: "0%", opacity: 1 }, { left: "100%", opacity: 1 }]);
		setTimeout(function () { go.disabled = false; }, ALL);
	});

	// ------------------------------------------------------------ the size chart
	var STEPS = [
		{ at: 18.5, tall: 9, top: 12.9, name: "You, start" },
		{ at: 36.5, tall: 10.6, top: 14.6, name: "You, 1 arm taken" },
		{ at: 53, tall: 12.8, top: 17.6, name: "You, 2 arms taken" },
		{ at: 75, tall: 15.6, top: 21.4, name: "You, 3 arms taken" },
		{ at: 103, tall: 19, top: 26.8, name: "You, 4 arms taken" },
		{ at: 148, tall: 23, top: 32, name: "You, end" },
	];
	var drag = document.getElementById("drag");
	var grow = document.getElementById("grow");
	var tag = document.getElementById("growtag");
	var stages = grow.querySelectorAll(".stage");
	var fold = document.querySelector(".fold");
	var first = STEPS[0].at;
	var last = STEPS[5].at;
	function walk(x) {
		// the arm is on once you stand next to the foe it came from
		var n = 0;
		while (n < 5 && x > STEPS[n + 1].at - 5) n++;
		var s = STEPS[n];
		grow.style.setProperty("--c", x.toFixed(2));
		grow.style.setProperty("--fy", s.top);
		grow.style.setProperty("--shade", s.tall * 0.95);
		stages.forEach(function (img, i) {
			img.classList.toggle("on", i === n);
		});
		// at the very start he stands inside the small one, whose name is already there
		tag.hidden = x < first + 4;
		tag.innerHTML = s.name + "<i>" + s.tall + " m</i>";
		drag.setAttribute("aria-valuetext", s.name + ", " + s.tall + " metres");
	}
	function follow(x) {
		if (fold.scrollWidth > fold.clientWidth + 4) {
			fold.scrollLeft = (x / 166) * fold.scrollWidth - fold.clientWidth / 2;
		}
	}
	// on a phone the chart is wider than the screen: begin at the small end
	if (fold.scrollWidth > fold.clientWidth + 4) {
		drag.value = first;
		walk(first);
	}
	drag.addEventListener("input", function () {
		cancelAnimationFrame(run);
		walk(+drag.value);
		follow(+drag.value);
	});
	// with the arrow keys you jump from arm to arm
	drag.addEventListener("keydown", function (e) {
		var way = { ArrowRight: 1, ArrowUp: 1, ArrowLeft: -1, ArrowDown: -1 }[e.key];
		if (!way) return;
		e.preventDefault();
		cancelAnimationFrame(run);
		var x = +drag.value;
		var stops = STEPS.filter(function (s) { return (s.at - x) * way > 0.4; });
		if (!stops.length) return;
		drag.value = stops[way > 0 ? 0 : stops.length - 1].at;
		walk(+drag.value);
		follow(+drag.value);
	});
	// on paper he stands at the end of the line
	addEventListener("beforeprint", function () { walk(last); });
	addEventListener("afterprint", function () { walk(+drag.value); });
	// the first time you scroll to the chart the Mecha walks through it once
	var run = 0;
	if (!calm && "IntersectionObserver" in window && fold.scrollWidth <= fold.clientWidth + 4) {
		var seen = new IntersectionObserver(function (hits) {
			if (!hits[0].isIntersecting) return;
			seen.disconnect();
			var from = performance.now();
			(function step(now) {
				var t = Math.min(1, Math.max(0, (now - from) / 5200));
				drag.value = first + (last - first) * t;
				walk(+drag.value);
				if (t < 1) run = requestAnimationFrame(step);
			})(from);
		}, { threshold: 0.6 });
		["wheel", "touchmove", "keydown"].forEach(function (kind) {
			addEventListener(kind, function () { seen.observe(document.getElementById("line")); }, { once: true, passive: true });
		});
	}
})();
