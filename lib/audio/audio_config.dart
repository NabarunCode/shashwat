/// Where Listen gets its audio (D31, D42).
///
/// Files sit in a private Cloudflare R2 bucket behind a free Worker on
/// workers.dev (cloudflare/audio-worker). The Worker answers only requests
/// signed with this key, which stops casual link sharing. The key ships in
/// the app, so it is not secret from a determined person (accepted, D42).
library;

/// The Worker's address. No custom domain (free plan only, D42).
const audioBaseUrl = 'https://shashwat-audio.shashwat-app.workers.dev';

/// The folder of every recording, on the server and on the phone (D31).
const audioVersion = 'v1';

/// The list of recordings this version of the app reads (D112). Every app
/// version keeps the list it was made with: codes 45 to 49 read
/// `manifest.json`, and that list and its files are never changed. New
/// recordings come with a new list and a new number here, together with
/// their word timings, so an older app never meets a file it can't handle.
const audioList = 'manifest-2.json';

/// The list codes 45 to 49 saved on the phone, used until [audioList] arrives.
const oldAudioList = 'manifest.json';

/// The signing key, kept as two byte lists so it is not one plain string
/// in the app file.
String audioSigningKey() =>
    String.fromCharCodes([for (var i = 0; i < _a.length; i++) _a[i] ^ _b[i]]);

const _a = <int>[
  106,
  78,
  227,
  36,
  191,
  39,
  206,
  150,
  12,
  86,
  110,
  35,
  10,
  176,
  71,
  103,
  198,
  120,
  59,
  49,
  168,
  239,
  145,
  215,
  232,
  191,
  97,
  115,
  67,
  191,
  161,
  19,
  7,
  188,
  138,
  158,
  9,
  232,
  88,
  191,
  4,
  38,
  129,
  139,
  165,
  3,
  210,
  124,
  114,
  50,
  54,
  240,
  137,
  131,
  31,
  151,
  202,
  159,
  84,
  101,
  204,
  199,
  153,
  86,
];
const _b = <int>[
  90,
  45,
  129,
  65,
  134,
  66,
  247,
  242,
  56,
  97,
  13,
  70,
  59,
  130,
  118,
  80,
  246,
  27,
  88,
  87,
  159,
  140,
  169,
  224,
  139,
  219,
  83,
  67,
  39,
  141,
  194,
  43,
  100,
  221,
  185,
  171,
  48,
  216,
  62,
  142,
  101,
  66,
  182,
  234,
  156,
  102,
  229,
  74,
  22,
  83,
  82,
  193,
  190,
  226,
  126,
  165,
  255,
  169,
  108,
  6,
  254,
  163,
  168,
  53,
];
