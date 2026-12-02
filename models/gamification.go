package models

import "math"

// XPForLevelNext — сколько суммарного XP нужно, чтобы достичь уровня level+1.
// Формула: 100 * n^1.5 (уровень 2 → 100 XP, уровень 3 → ~283 XP, ...).
func XPForLevelNext(level int) int64 {
	if level < 1 {
		level = 1
	}
	return int64(100 * math.Pow(float64(level), 1.5))
}

// LevelFromXP — уровень по накопленному опыту.
func LevelFromXP(xp int64) int {
	level := 1
	for xp >= XPForLevelNext(level) {
		level++
	}
	return level
}

// TeamCoefficient — множитель сложности командного челленджа.
// Чем больше друзей, тем ЛЕГЧЕ одиночные цели (меньше коэффициент),
// но сам коэффициент растёт нелинейно и «тянет» награду вверх.
// 1 участник → 1.0, дальше асимптотика ~ 1/(0.45+0.55/n).
func TeamCoefficient(teamSize int) float64 {
	if teamSize < 1 {
		teamSize = 1
	}
	return 1.0 / (0.45 + 0.55/float64(teamSize))
}

// EffectiveTeamTarget — фактическая цель командного челленджа.
func EffectiveTeamTarget(baseTarget, teamSize int) int {
	t := float64(baseTarget) * TeamCoefficient(teamSize)
	n := int(math.Round(t))
	if n < 1 {
		n = 1
	}
	return n
}
