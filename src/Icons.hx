package mods.training_floor;

import openfl.display.CapsStyle;
import openfl.display.JointStyle;
import openfl.display.LineScaleMode;
import openfl.display.Shape;

/**
 * The small drawings of the screens, 24 x 24 around their middle. They are icons of Lucide (https://lucide.dev,
 * github.com/lucide-icons/lucide at 92e9f31), under the licenses at the end of this file: only moved to be centred (and one
 * made of a skull and a half), their arcs, circles and lines written as curves. The mod never goes online for them.
 */
class Icons {
	public static function make(name:String, size:Float, color:Int):Shape {
		var one = new Shape();
		var g = one.graphics;
		g.lineStyle(2.5, color, 1, false, LineScaleMode.NORMAL, CapsStyle.ROUND, JointStyle.ROUND);
		var steps = path(name).split(" ");
		var i = 0;
		while (i < steps.length) {
			var count = steps[i] == "C" ? 6 : 2;
			if (i + count >= steps.length)
				break;
			var v = [for (k in 1...count + 1) Std.parseFloat(steps[i + k])];
			if (steps[i] == "M")
				g.moveTo(v[0], v[1]);
			else if (steps[i] == "L")
				g.lineTo(v[0], v[1]);
			else
				g.cubicCurveTo(v[0], v[1], v[2], v[3], v[4], v[5]);
			i += count + 1;
		}
		one.scaleX = size / 24;
		one.scaleY = size / 24;
		return one;
	}

	/** An icon's strokes, around 0,0: M (move to), L (line to) and C (curve to). */
	static function path(name:String):String {
		// x
		if (name == "clear")
			return "M 6 -6 L -6 6 M -6 -6 L 6 6";
		// plus
		if (name == "plus")
			return "M -7 0 L 7 0 M 0 -7 L 0 7";
		// minus
		if (name == "minus")
			return "M -7 0 L 7 0";
		// swords
		if (name == "swords")
			return "M 1 7 L 7 1 M 2.5 5.5 L -8.41 -5.41 C -8.76 -5.8 -8.97 -6.3 -8.98 -6.83 L -9 -9 L -6.83 -9 C -6.3 -8.97 -5.8 -8.76 -5.43 -8.4 L 5.5 2.5 M 2.83 -5.83 L 5.41 -8.41 C 5.8 -8.76 6.3 -8.97 6.83 -8.98 L 9 -9 L 9 -6.83 C 8.97 -6.3 8.76 -5.8 8.4 -5.43 L 5.83 -2.83 M 4 4 L 8 8 M 7 9 L 9 7 M -7 2 L -3 6 M -7 9 L -9 7 M -4.5 4.5 L -8 8";
		// skull
		if (name == "skull")
			return "M 0.5 5 L 0 4 L -0.5 5 L 0.5 5 M 3 10 C 3.55 10 4 9.55 4 9 L 4 8 C 4.91 8.66 6.11 8.24 6.58 7.24 C 7.06 6.24 6.64 5.05 5.65 4.57 C 8.78 1.72 8.78 -3.34 5.66 -6.47 C 2.53 -9.59 -2.53 -9.59 -5.66 -6.47 C -8.78 -3.34 -8.78 1.72 -5.66 4.85 C -6.64 5.05 -7.06 6.24 -6.58 7.24 C -6.11 8.24 -4.91 8.66 -3.91 8.18 L -4 9 C -4 9.55 -3.55 10 -3 10 L 3 10 M 2 0 C 2 -0.55 2.45 -1 3 -1 C 3.55 -1 4 -0.55 4 0 C 4 0.55 3.55 1 3 1 C 2.45 1 2 0.55 2 0 M -4 0 C -4 -0.55 -3.55 -1 -3 -1 C -2.45 -1 -2 -0.55 -2 0 C -2 0.55 -2.45 1 -3 1 C -3.55 1 -4 0.55 -4 0";
		// skull, with half of a second one behind it
		if (name == "skulls")
			return "M 1.51 4.36 C 2.62 5.21 1.36 6.72 -0.24 6.72 L -0.24 7.56 C -0.24 8.02 -0.62 8.4 -1.08 8.4 L -6.12 8.4 C -6.58 8.4 -6.96 8.02 -6.96 7.56 L -6.96 6.72 C -8.56 6.72 -9.82 5.21 -8.71 4.36 C -11.03 1.65 -10.82 -2.41 -8.23 -4.87 C -5.63 -7.34 -1.57 -7.34 1.03 -4.87 C 3.62 -2.41 3.83 1.65 1.51 4.36 M -6.79 0 C -6.79 -0.37 -6.49 -0.67 -6.12 -0.67 C -5.75 -0.67 -5.45 -0.37 -5.45 0 C -5.45 0.37 -5.75 0.67 -6.12 0.67 C -6.49 0.67 -6.79 0.37 -6.79 0 M -1.75 0 C -1.75 -0.37 -1.45 -0.67 -1.08 -0.67 C -0.71 -0.67 -0.41 -0.37 -0.41 0 C -0.41 0.37 -0.71 0.67 -1.08 0.67 C -1.45 0.67 -1.75 0.37 -1.75 0 M 3.61 -6.69 C 6.33 -6.93 8.93 -5.5 10.17 -3.08 C 11.42 -0.65 11.08 2.29 9.31 4.36 C 10.42 5.21 9.16 6.72 7.56 6.72 L 7.56 7.56 C 7.56 8.02 7.18 8.4 6.72 8.4 L 5.21 8.4 M 6.05 0 C 6.05 -0.37 6.35 -0.67 6.72 -0.67 C 7.09 -0.67 7.39 -0.37 7.39 0 C 7.39 0.37 7.09 0.67 6.72 0.67 C 6.35 0.67 6.05 0.37 6.05 0";
		// scroll-text
		if (name == "log")
			return "M 3 0 L -2 0 M 3 -4 L -2 -4 M 7 5 L 7 -7 C 7 -8.1 6.1 -9 5 -9 L -8 -9 M -4 9 L 8 9 C 9.1 9 10 8.1 10 7 L 10 6 C 10 5.45 9.55 5 9 5 L -1 5 C -1.55 5 -2 5.45 -2 6 L -2 7 C -2 8.1 -2.9 9 -4 9 C -5.1 9 -6 8.1 -6 7 L -6 -7 C -6 -8.1 -6.9 -9 -8 -9 C -9.1 -9 -10 -8.1 -10 -7 L -10 -5 C -10 -4.45 -9.55 -4 -9 -4 L -6 -4";
		// heart
		if (name == "heart")
			return "M -10 -2.5 C -11.43 -5.21 -10.01 -8.39 -7.17 -9.47 C -4.34 -10.56 -1.16 -9.14 -0.07 -6.31 C -0.18 -5.97 0.18 -5.97 0.4 -6.19 C 1.16 -9.13 4.34 -10.55 7.17 -9.46 C 10 -8.38 11.42 -5.2 10.33 -2.37 C 10 -0.21 8.5 1.5 7 3 L 1.51 8.31 C 0.65 9.01 -0.62 9.02 -1.41 8.25 L -7 3 C -8.5 1.5 -10 -0.2 -10 -2.5";
		// droplet
		if (name == "mana")
			return "M 0 10 C 3.87 10 7 6.87 7 3 C 7 1 6 -0.9 4 -2.5 C 2 -4.1 0.5 -6.5 0 -9 C -0.5 -6.5 -2 -4.1 -4 -2.5 C -6 -0.9 -7 1 -7 3 C -7 6.87 -3.87 10 0 10";
		// zap
		if (name == "buster")
			return "M 3.91 -8 C 4.39 -8.68 4.18 -9.61 3.48 -10.05 C 2.78 -10.49 1.85 -10.28 1.41 -9.58 L -7.56 -0.56 C -8.37 -0.35 -8.73 0.53 -8.42 1.29 C -8.1 2.06 -7.22 2.42 -6.46 2.11 L -2.5 2 C -2.24 2.12 -2.06 2.38 -2.1 2.65 L -3.91 8 C -4.39 8.68 -4.18 9.61 -3.48 10.05 C -2.78 10.49 -1.85 10.28 -1.41 9.58 L 7.56 0.56 C 8.37 0.35 8.73 -0.53 8.42 -1.29 C 8.1 -2.06 7.22 -2.42 6.46 -2.11 L 2.5 -2 C 2.33 -1.77 2.02 -1.82 1.86 -2.04 C 1.7 -2.27 1.75 -2.58 1.98 -2.74 L 3.91 -8";
		// play
		if (name == "play")
			return "M -7 -7 C -7.78 -7.83 -7.45 -9.05 -6.49 -9.6 C -5.53 -10.15 -4.31 -9.82 -3.76 -8.86 L 8 -1.73 C 9.11 -2 10.01 -1.11 10.01 0 C 10.01 1.1 9.11 2 8.01 2 L -3.99 8.73 C -4.31 9.82 -5.53 10.15 -6.49 9.6 C -7.45 9.05 -7.78 7.83 -7.23 6.87 L -7 -7";
		// users
		if (name == "horde")
			return "M 4 9 L 4 7 C 4 4.79 2.21 3 0 3 L -6 3 C -8.21 3 -10 4.79 -10 7 L -10 9 M 4 -8.87 C 6.21 -9 8 -7.21 8 -5 C 8 -2.79 6.21 -1 4 -1 M 10 9 L 10 7 C 9.69 5.32 8.55 3.85 6.93 3.36 M -7 -5 C -7 -7.21 -5.21 -9 -3 -9 C -0.79 -9 1 -7.21 1 -5 C 1 -2.79 -0.79 -1 -3 -1 C -5.21 -1 -7 -2.79 -7 -5";
		// paw-print
		if (name == "pet")
			return "M -3 -8 C -3 -9.1 -2.1 -10 -1 -10 C 0.1 -10 1 -9.1 1 -8 C 1 -6.9 0.1 -6 -1 -6 C -2.1 -6 -3 -6.9 -3 -8 M 4 -4 C 4 -5.1 4.9 -6 6 -6 C 7.1 -6 8 -5.1 8 -4 C 8 -2.9 7.1 -2 6 -2 C 4.9 -2 4 -2.9 4 -4 M 6 4 C 6 2.9 6.9 2 8 2 C 9.1 2 10 2.9 10 4 C 10 5.1 9.1 6 8 6 C 6.9 6 6 5.1 6 4 M -3 -2 C -0.24 -2 2 0.24 2 3 L 2 6.5 C 2.33 8.4 1.02 10.19 -0.89 10.48 C -2.8 10.77 -4.59 9.46 -4.88 7.55 C -5.27 6.17 -6.17 5.27 -7.54 4.84 C -9.46 4.59 -10.77 2.8 -10.48 0.89 C -10.19 -1.02 -8.4 -2.33 -6.49 -2.04 L -3 -2";
		// sword
		if (name == "sword")
			return "M -1 7 L -7 1 M -7 9 L -9 7 M -4 4 L -8 8 M -2.5 5.5 L 8.41 -5.41 C 8.76 -5.8 8.97 -6.3 8.98 -6.83 L 9 -9 L 6.83 -9 C 6.3 -8.97 5.8 -8.76 5.43 -8.4 L -5.5 2.5";
		// bow-arrow
		if (name == "bow")
			return "M 5 -9 L 9 -9 L 9 -5 M 6.57 -0.92 C 8.16 1.83 8.54 5.07 7.77 8.15 C 7.98 8.68 7.63 9.33 7.01 9.52 C 6.4 9.72 5.74 9.37 5.55 8.76 L 2 5 M -5 -2 L -8.71 -5.71 C -9.38 -5.74 -9.72 -6.4 -9.53 -7.02 C -9.33 -7.63 -8.68 -7.97 -8.06 -7.78 C -5.07 -8.53 -1.83 -8.15 0.99 -6.7 M -5 2 C -5.44 2.03 -5.87 2.21 -6.19 2.52 L -8.85 5.15 C -9.12 5.22 -9.24 5.51 -9.14 5.76 C -9.03 6.02 -8.74 6.14 -8.49 6.04 L -7 6 C -6.45 6 -6 6.45 -6 7 L -6 8.5 C -6.14 8.74 -6.02 9.03 -5.76 9.14 C -5.51 9.24 -5.22 9.12 -5.11 8.87 L -2.5 6.21 C -2.21 5.87 -2.03 5.44 -2.03 5 L -2 3 C -2 2.45 -2.45 2 -3 2 L -5 2 M -2.29 2.29 L 9 -9";
		// wand-sparkles
		if (name == "magic")
			return "M 9.64 -8.36 L 8.36 -9.64 C 7.88 -10.11 7.12 -10.11 6.64 -9.64 L -9.64 6.64 C -10.11 7.12 -10.11 7.88 -9.64 8.36 L -8.36 9.64 C -7.88 10.1 -7.12 10.1 -6.65 9.63 L 9.64 -6.64 C 10.1 -7.12 10.1 -7.88 9.63 -8.35 M 2 -5 L 5 -2 M -7 -6 L -7 -2 M 7 2 L 7 6 M -2 -10 L -2 -8 M -5 -4 L -9 -4 M 9 4 L 5 4 M -1 -9 L -3 -9";
		// shield
		if (name == "shield")
			return "M 8 1 C 8 6 4.5 8.5 0.34 9.95 C 0.12 10.02 -0.11 10.01 -0.33 9.94 C -4.5 8.5 -8 6 -8 1 L -8 -6 C -8 -6.55 -7.55 -7 -7 -7 C -5 -7 -2.5 -8.2 -0.76 -9.72 C -0.37 -10.24 0.37 -10.24 0.83 -9.79 C 2.51 -8.19 5 -7 7 -7 C 7.55 -7 8 -6.55 8 -6 L 8 1";
		// square-check
		if (name == "check")
			return "M -7 -9 L 7 -9 C 8.1 -9 9 -8.1 9 -7 L 9 7 C 9 8.1 8.1 9 7 9 L -7 9 C -8.1 9 -9 8.1 -9 7 L -9 -7 C -9 -8.1 -8.1 -9 -7 -9 L -7 -9 M 4 -3 L -1.5 2.5 L -4 0";
		// chart-column
		if (name == "chart")
			return "M -9 -9 L -9 7 C -9 8.1 -8.1 9 -7 9 L 9 9 M 6 5 L 6 -3 M 1 5 L 1 -7 M -4 5 L -4 2";
		// refresh-cw
		if (name == "again")
			return "M -9 0 C -9 -4.97 -4.97 -9 0 -9 C 2.55 -9.13 5 -8.13 6.83 -6.35 L 9 -4 M 9 -9 L 9 -4 L 4 -4 M 9 0 C 9 4.97 4.97 9 0 9 C -2.55 9.13 -5 8.13 -6.83 6.35 L -9 4 M -4 4 L -9 4 L -9 9";
		// timer-off
		if (name == "rest")
			return "M -2 -10 L 2 -10 M -7.4 -1 C -8.64 1.98 -7.97 5.41 -5.7 7.7 C -3.41 9.97 0.02 10.64 3 9.4 M -4.6 -4.6 C -1.38 -6.83 2.97 -6.41 5.7 -3.6 C 8.42 -0.86 8.8 3.43 6.6 6.6 M -10 -10 L 10 10 M 0 0 L 0 -2";
		// fast-forward
		if (name == "fast")
			return "M 0 -6 C 0 -6.81 0.49 -7.54 1.23 -7.85 C 1.98 -8.16 2.84 -7.99 3.41 -7.41 L 9.41 -1.41 C 10.19 -0.63 10.19 0.63 9.41 1.41 L 3.41 7.41 C 2.84 7.99 1.98 8.16 1.23 7.85 C 0.49 7.54 0 6.81 0 6 L 0 -6 M -10 -6 C -10 -6.81 -9.51 -7.54 -8.77 -7.85 C -8.02 -8.16 -7.16 -7.99 -6.59 -7.41 L -0.59 -1.41 C 0.19 -0.63 0.19 0.63 -0.59 1.41 L -6.59 7.41 C -7.16 7.99 -8.02 8.16 -8.77 7.85 C -9.51 7.54 -10 6.81 -10 6 L -10 -6";
		// biohazard
		if (name == "other")
			return "M -2 -0.1 C -2 -1.2 -1.1 -2.1 0 -2.1 C 1.1 -2.1 2 -1.2 2 -0.1 C 2 1 1.1 1.9 0 1.9 C -1.1 1.9 -2 1 -2 -0.1 M -5.3 -8.6 C -6.2 -6.1 -5.3 -3.4 -3.1 -1.9 C -5.5 -3 -8.3 -2.4 -10 -0.4 M -3.1 -1.9 L -1.7 -1.1 M 5.3 -8.6 C 6.2 -6.1 5.3 -3.4 3.1 -1.9 C 5.5 -3.1 8.3 -2.5 10 -0.4 M 3.1 -1.9 L 1.7 -1.1 M 4.7 8.8 C 2.1 8.4 0.1 6.2 0 3.5 C -0.2 6.1 -2.1 8.3 -4.7 8.7 M 0 1.9 L 0 3.5 M 1.5 -6.6 C 0.5 -6.8 -0.5 -6.8 -1.5 -6.6 M 5 4.4 C 5.7 3.7 6.2 2.8 6.5 1.9 M -6.5 1.9 C -6.2 2.8 -5.7 3.7 -5 4.4";
		// chevron-left
		if (name == "left")
			return "M 3 6 L -3 0 L 3 -6";
		// chevron-right
		if (name == "right")
			return "M -3 6 L 3 0 L -3 -6";
		// maximize
		if (name == "full")
			return "M -4 -9 L -7 -9 C -8.1 -9 -9 -8.1 -9 -7 L -9 -4 M 9 -4 L 9 -7 C 9 -8.1 8.1 -9 7 -9 L 4 -9 M -9 4 L -9 7 C -9 8.1 -8.1 9 -7 9 L -4 9 M 4 9 L 7 9 C 8.1 9 9 8.1 9 7 L 9 4";
		// minimize
		if (name == "small")
			return "M -4 -9 L -4 -6 C -4 -4.9 -4.9 -4 -6 -4 L -9 -4 M 9 -4 L 6 -4 C 4.9 -4 4 -4.9 4 -6 L 4 -9 M -9 4 L -6 4 C -4.9 4 -4 4.9 -4 6 L -4 9 M 4 9 L 4 6 C 4 4.9 4.9 4 6 4 L 9 4";
		// circle-question-mark
		if (name == "help")
			return "M 10 0 C 10 5.52 5.52 10 0 10 C -5.52 10 -10 5.52 -10 0 C -10 -5.52 -5.52 -10 0 -10 C 5.52 -10 10 -5.52 10 0 M -2.91 -3 C -2.47 -4.24 -1.3 -5.05 0 -5 C 1.65 -4.98 2.93 -3.64 2.92 -2 C 2.92 0 -0.08 1 -0.08 1 M 0 5 L 0.01 5";
		// shirt
		if (name == "skin")
			return "M 8.38 -8.54 L 4 -10 C 4 -7.79 2.21 -6 0 -6 C -2.21 -6 -4 -7.79 -4 -10 L -8.38 -8.54 C -9.32 -8.23 -9.88 -7.28 -9.72 -6.31 L -9.14 -2.84 C -9.06 -2.35 -8.64 -2 -8.15 -2 L -6 -2 L -6 8 C -6 9.1 -5.1 10 -4 10 L 4 10 C 5.1 10 6 9.1 6 8 L 6 -2 L 8.15 -2 C 8.64 -2 9.06 -2.35 9.14 -2.84 L 9.72 -6.31 C 9.88 -7.28 9.32 -8.23 8.38 -8.54";
		return "";
	}
}

/*
The licenses of the icons above: the whole LICENSE file of Lucide. "clear" (its "x"), "plus", "minus", "help" (its "help-circle"), "full" (its "maximize")
and "small" (its "minimize") come from Feather, under the MIT License; the others are under the ISC License.

ISC License

Copyright (c) 2026 Lucide Icons and Contributors

Permission to use, copy, modify, and/or distribute this software for any
purpose with or without fee is hereby granted, provided that the above
copyright notice and this permission notice appear in all copies.

THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES
WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF
MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR
ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES
WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN
ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF
OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

---

The following Lucide icons are derived from the Feather project:

airplay, alert-circle, alert-octagon, alert-triangle, aperture, arrow-down-circle, arrow-down-left, arrow-down-right,
arrow-down, arrow-left-circle, arrow-left, arrow-right-circle, arrow-right, arrow-up-circle, arrow-up-left,
arrow-up-right, arrow-up, at-sign, calendar, cast, check, chevron-down, chevron-left, chevron-right, chevron-up,
chevrons-down, chevrons-left, chevrons-right, chevrons-up, circle, clipboard, clock, code, columns, command, compass,
corner-down-left, corner-down-right, corner-left-down, corner-left-up, corner-right-down, corner-right-up,
corner-up-left, corner-up-right, crosshair, database, divide-circle, divide-square, dollar-sign, download,
external-link, feather, frown, hash, headphones, help-circle, info, italic, key, layout, life-buoy, link-2, link,
loader, lock, log-in, log-out, maximize, meh, minimize, minimize-2, minus-circle, minus-square, minus, monitor, moon,
more-horizontal, more-vertical, move, music, navigation-2, navigation, octagon, pause-circle, percent, plus-circle,
plus-square, plus, power, radio, rss, search, server, share, shopping-bag, sidebar, smartphone, smile, square,
table-2, tablet, target, terminal, trash-2, trash, triangle, tv, type, upload, x-circle, x-octagon, x-square, x,
zoom-in, zoom-out

The MIT License (MIT) (for the icons listed above)

Copyright (c) 2013-present Cole Bemis

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
*/
