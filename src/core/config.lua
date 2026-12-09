-- Tutti i numeri regolabili del gioco (spec sezioni 7, 8, 9, 10).
return {
  startLives = 5, maxLives = 9, maxJokers = 5, startBots = 3, maxBots = 7, startCoins = 4,
  handSizes = {5, 4, 3, 2, 1}, bossEvery = 3, baseFiches = 10,
  giroBaseCoins = 3, coinPerHit = 1, interestPer = 5, interestMax = 5, bossBonusCoins = 3,
  jokerPrice = {comune = 4, noncomune = 6, raro = 8},
  rarityWeights = {comune = 65, noncomune = 28, raro = 7},
  shopOffers = 3, rerollBase = 2, rerollStep = 1, lifePrice = 5, lifePriceStep = 3,
  botLevels = {
    {fromGiro = 1, name = "principiante", noise = 0.30, counts = false, readsPredictions = false},
    {fromGiro = 3, name = "esperto",      noise = 0.15, counts = true,  readsPredictions = false},
    {fromGiro = 6, name = "maestro",      noise = 0.05, counts = true,  readsPredictions = true},
  },
  botDelay = {0.35, 0.8},
  botNames = {"Zio Gino", "Nonna Pina", "Il Geometra", "Don Peppe", "La Contessa", "Bepi", "Tonino"},
}
