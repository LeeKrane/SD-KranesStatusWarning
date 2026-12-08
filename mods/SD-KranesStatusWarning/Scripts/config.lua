return {
    language = "auto",

    warnAt = {
        health = 50,
        hunger = 30,
        thirst = 30,
        radiation = 50,
    },
    criticalAt = {
        health = 25,
        hunger = 15,
        thirst = 15,
        radiation = 25,
    },

    gearWarnings = true,
    gearWarnAt = 20,
    gearCriticalAt = 10,
    gearFailingAt = 5,

    medicalWarnings = true,

    sound = true,
    soundVolume = 0.8,

    colorText = true,
    icons = true,
    colors = {
        warn = { 1.0, 0.8, 0.1 },
        crit = { 1.0, 0.2, 0.15 },
    },

    messageSeconds = 5,

    invertHungerThirst = false,

    debug = false,
}
