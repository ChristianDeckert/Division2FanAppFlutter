/// The engine's JSON decoding with Swift `Decodable` semantics, for app types stored next to
/// engine types (saved builds, share links): the same `DecodingError`s and coding paths.
library;

export 'src/json_coding.dart'
    show
        JsonObject,
        decodeInt,
        decodeJsonText,
        decodeList,
        decodeObject,
        decodeString,
        decodingNested;
