import AVFoundation
import Foundation

enum SpeechSpeed: String, CaseIterable {
    case normal, slow

    var title: String { self == .normal ? "Normal" : "Slow" }

    var rate: Float {
        switch self {
        case .normal: AVSpeechUtteranceDefaultSpeechRate
        case .slow: AVSpeechUtteranceDefaultSpeechRate * 0.72
        }
    }
}

enum SpeechVoices {
    static let speedKey = "speech.speed"
    static let englishLocale = "en-US"
    static let spanishLocale = "es-MX"

    static func preferenceKey(for locale: String) -> String { "speech.voice.\(locale)" }

    static func preferredSpeed(in defaults: UserDefaults = .standard) -> SpeechSpeed {
        defaults.string(forKey: speedKey).flatMap(SpeechSpeed.init(rawValue:)) ?? .normal
    }

    static func installed() -> [AVSpeechSynthesisVoice] {
        AVSpeechSynthesisVoice.speechVoices().filter {
            $0.voiceTraits.intersection([.isNoveltyVoice, .isPersonalVoice]).isEmpty
        }
    }

    static func ranked(for locale: String, in voices: [AVSpeechSynthesisVoice]) -> [AVSpeechSynthesisVoice] {
        let language = Locale.Language(identifier: locale).languageCode
        return voices.filter {
            Locale.Language(identifier: $0.language).languageCode == language
        }.sorted {
            let left = priority($0, locale: locale)
            let right = priority($1, locale: locale)
            if left != right { return left > right }
            return $0.identifier < $1.identifier
        }
    }

    static func select(for locale: String, from rankedVoices: [AVSpeechSynthesisVoice],
                       in defaults: UserDefaults = .standard) -> AVSpeechSynthesisVoice? {
        let preferredID = defaults.string(forKey: preferenceKey(for: locale))
        return rankedVoices.first { $0.identifier == preferredID } ?? rankedVoices.first
    }

    static func utterance(_ text: String, voice: AVSpeechSynthesisVoice, speed: SpeechSpeed) -> AVSpeechUtterance {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = speed.rate
        return utterance
    }

    static func label(for voice: AVSpeechSynthesisVoice) -> String {
        var parts = [voice.name, voice.language]
        switch voice.quality {
        case .premium: parts.append("Premium")
        case .enhanced: parts.append("Enhanced")
        default: break
        }
        return parts.joined(separator: " · ")
    }

    private static func priority(_ voice: AVSpeechSynthesisVoice, locale: String) -> Int {
        let exact = Locale(identifier: voice.language).identifier == Locale(identifier: locale).identifier
        let quality: Int
        switch voice.quality {
        case .premium: quality = 2
        case .enhanced: quality = 1
        default: quality = 0
        }
        // Apple reports the same quality for several built-in voices, including legacy ones.
        let familiarFallback = (locale == englishLocale && voice.name == "Samantha") ||
                               (locale == spanishLocale && voice.name == "Paulina")
        return (exact ? 6 : 0) + quality * 2 + (exact && familiarFallback ? 1 : 0)
    }
}
