import Foundation

/// A deck of things to guess. Shared by every game in the app: the forehead
/// game reads words off it, and later games (charades, hot seat) read the same
/// deck differently. That sharing is the reason this is one app rather than
/// several - make one deck about your friend group and every game knows it.
struct Deck: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var emoji: String
    /// One line under the title. For AI-made decks this is the prompt that
    /// made it, so a deck is honest about where it came from.
    var blurb: String
    var cards: [String]
    var isBuiltIn: Bool = false
    var createdAt: Date = Date()

    /// Shuffled copy for a round, so two rounds never run the same order.
    func dealt() -> [String] { cards.shuffled() }

    static let builtIns: [Deck] = [
        Deck(title: "Movies", emoji: "🎬",
             blurb: "Act it out, quote it, hum the theme",
             cards: ["Titanic", "The Matrix", "Jaws", "Frozen", "Inception", "Shrek", "Jurassic Park",
                     "Finding Nemo", "The Lion King", "Spider-Man", "Home Alone", "Toy Story",
                     "Mean Girls", "Rocky", "Barbie", "Oppenheimer", "Top Gun", "Grease",
                     "The Godfather", "Twilight", "Star Wars", "Harry Potter", "Elf", "Up"],
             isBuiltIn: true),
        Deck(title: "Animals", emoji: "🦁",
             blurb: "Sounds encouraged. Strongly.",
             cards: ["Giraffe", "Penguin", "Octopus", "Kangaroo", "Sloth", "Flamingo", "Chihuahua",
                     "T-Rex", "Goldfish", "Cow", "Bald eagle", "Hamster", "Crab", "Llama",
                     "Bat", "Peacock", "Walrus", "Seagull", "Ant", "Pug"],
             isBuiltIn: true),
        Deck(title: "Celebrities", emoji: "⭐",
             blurb: "Do the voice. Do the walk.",
             cards: ["Taylor Swift", "Elon Musk", "Gordon Ramsay", "Beyoncé", "The Rock",
                     "Snoop Dogg", "Oprah", "Kanye", "Keanu Reeves", "Kim Kardashian",
                     "Bob Ross", "Mr. Beast", "Rihanna", "Nicolas Cage", "LeBron James",
                     "Drake", "Bad Bunny", "Adele", "Danny DeVito", "Lizzo"],
             isBuiltIn: true),
        Deck(title: "Act It Out", emoji: "🎭",
             blurb: "No words. Only limbs.",
             cards: ["Brushing teeth", "Parallel parking", "Proposing", "Surfing", "Milking a cow",
                     "Sneezing", "Falling asleep in class", "Karaoke", "Changing a tire",
                     "Walking a dog that won't walk", "Yoga", "Waiting for a text back",
                     "Losing your keys", "First day at the gym", "Making a TikTok",
                     "Eating spaghetti", "Getting a tattoo", "Job interview", "Boxing", "Ice skating"],
             isBuiltIn: true),
        Deck(title: "Accents", emoji: "🗣️",
             blurb: "Describe anything, in the accent",
             cards: ["Australian", "Southern", "Irish", "Pirate", "British butler", "Valley girl",
                     "Cowboy", "Surfer", "New York cabbie", "Robot", "Scottish", "Sports announcer",
                     "Whisper", "Opera singer", "Auctioneer", "Golf commentator"],
             isBuiltIn: true),
    ]
}

/// A finished round, kept so the app can show a scoreboard and a streak.
struct RoundResult: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var date: Date = Date()
    var deckTitle: String
    var deckEmoji: String
    var correct: [String]
    var passed: [String]
    var seconds: Int

    var score: Int { correct.count }
}
