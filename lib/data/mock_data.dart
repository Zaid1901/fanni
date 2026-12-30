import 'models.dart';

/// Sample data for the demo that runs without a server.
const sampleTechnicians = <Technician>[
  Technician(
    id: 1,
    name: 'بشار تيّم',
    trade: Trade.tiling,
    city: 'عمّان',
    district: 'طبربور',
    distanceKm: 2.4,
    rating: 4.8,
    reviewsCount: 124,
    years: 9,
    certLevel: 3,
    certReviewed: true,
    bio: 'بليط بخبرة 9 سنين. بشتغل بورسلان وسيراميك وحجر، وبسلّم الشغل نظيف وعلى الموعد.',
    works: [
      Work('تبليط واجهة منزل ريفي', 350, 500, 1),
      Work('حمام 6 متر سيراميك', 90, 140, 2),
      Work('أرضية صالون بورسلان', 200, 320, 3),
    ],
    reviews: [
      Review('أم خالد', 5, 'شغل مرتب وخلّص قبل الموعد بيوم.', 'قبل أسبوع'),
      Review('معتز', 4, 'السعر طلع قريب من اللي حكاه بالأول.', 'قبل شهر'),
    ],
  ),
  Technician(
    id: 2,
    name: 'أحمد النجار',
    trade: Trade.carpentry,
    city: 'عمّان',
    district: 'ماركا',
    distanceKm: 4.1,
    rating: 4.6,
    reviewsCount: 87,
    years: 8,
    certLevel: 4,
    certReviewed: true,
    bio: 'خبرة أكثر من 8 سنوات في أعمال النجارة والتأثيث. مطابخ، خزائن، وأبواب تفصيل.',
    works: [
      Work('خزانة حائط 3 متر', 280, 400, 4),
      Work('مطبخ خشب لاتيه', 900, 1300, 5),
    ],
    reviews: [Review('رنا', 5, 'دقيق بالقياسات والتشطيب ممتاز.', 'قبل 3 أيام')],
  ),
  Technician(
    id: 3,
    name: 'محمود الخطيب',
    trade: Trade.electric,
    city: 'عمّان',
    district: 'جبل الحسين',
    distanceKm: 1.2,
    rating: 4.9,
    reviewsCount: 203,
    years: 12,
    certLevel: 4,
    certReviewed: true,
    bio: 'كهربائي منازل ومحلات. تمديدات، لوحات، وإنارة. بشتغل طوارئ.',
    works: [
      Work('تمديد كهرباء شقة 120 متر', 400, 600, 6),
      Work('تركيب لوحة توزيع', 60, 90, 7),
    ],
    reviews: [
      Review('أبو يوسف', 5, 'إجا بنص ساعة وحل المشكلة.', 'أمس'),
      Review('سلمى', 5, 'شرحلي المشكلة قبل ما يبلّش.', 'قبل أسبوعين'),
    ],
  ),
  Technician(
    id: 4,
    name: 'سامر عودة',
    trade: Trade.plumbing,
    city: 'الزرقاء',
    district: 'الزرقاء الجديدة',
    distanceKm: 18.5,
    rating: 4.4,
    reviewsCount: 56,
    years: 6,
    certLevel: 2,
    bio: 'سبّاك. تسليك، تمديدات، وتركيب أطقم حمامات.',
    works: [
      Work('تمديد مواسير حمام', 120, 180, 8),
      Work('تركيب سخان شمسي', 70, 110, 9),
    ],
    reviews: [Review('هاني', 4, 'شغله منيح بس تأخر شوي عن الموعد.', 'قبل شهر')],
  ),
  Technician(
    id: 5,
    name: 'خالد حداد',
    trade: Trade.painting,
    city: 'إربد',
    district: 'الحي الشرقي',
    distanceKm: 72,
    rating: 4.7,
    reviewsCount: 98,
    years: 10,
    bio: 'دهّان. دهان داخلي وخارجي، ديكورات، وورق جدران.',
    works: [
      Work('دهان شقة 3 غرف', 220, 300, 10),
      Work('ديكور جدار صالون', 80, 130, 11),
    ],
    reviews: [
      Review('لينا', 5, 'الألوان طلعت متل ما بدي بالزبط.', 'قبل أسبوع'),
    ],
  ),
  Technician(
    id: 6,
    name: 'يزن العبادي',
    trade: Trade.ac,
    city: 'عمّان',
    district: 'خلدا',
    distanceKm: 6.8,
    rating: 4.5,
    reviewsCount: 41,
    years: 5,
    certLevel: 3,
    bio: 'فني تكييف وتبريد. تركيب، صيانة، وتعبئة غاز.',
    works: [
      Work('تركيب مكيف سبليت', 35, 50, 12),
      Work('صيانة وتنظيف مكيفين', 25, 40, 13),
    ],
    reviews: [Review('فراس', 4, 'سريع وسعره معقول.', 'قبل أسبوعين')],
  ),
];

final samplePosts = <Post>[
  Post(
    sampleTechnicians[0],
    'الحمدلله، اليوم أنهينا تبليط واجهة منزل ريفي.',
    sampleTechnicians[0].works[0],
    'قبل ساعتين',
  ),
  Post(
    sampleTechnicians[2],
    'تمديد كهرباء كامل لشقة جديدة، جاهزة للتسليم.',
    sampleTechnicians[2].works[0],
    'قبل 5 ساعات',
  ),
  Post(
    sampleTechnicians[1],
    'خزانة حائط تفصيل، خشب لاتيه مع تشطيب مات.',
    sampleTechnicians[1].works[0],
    'أمس',
  ),
  Post(
    sampleTechnicians[4],
    'دهان شقة 3 غرف خلال 4 أيام.',
    sampleTechnicians[4].works[0],
    'قبل يومين',
  ),
];

const cities = ['عمّان', 'الزرقاء', 'إربد'];

const sampleAreas = [
  Area(11, 'طبربور', 'عمّان'),
  Area(12, 'ماركا', 'عمّان'),
  Area(13, 'جبل الحسين', 'عمّان'),
  Area(14, 'خلدا', 'عمّان'),
  Area(15, 'الجبيهة', 'عمّان'),
  Area(21, 'الحي الشرقي', 'إربد'),
  Area(22, 'الحي الجنوبي', 'إربد'),
  Area(31, 'الزرقاء الجديدة', 'الزرقاء'),
  Area(32, 'حي معصوم', 'الزرقاء'),
];

/// Two ready-made demo accounts for testers. Fake people, fake credentials.
const demoCustomer = Account(
  id: 201,
  name: 'ليث حداد',
  email: 'zaboon@fanni.demo',
  password: 'fanni2026',
  isTech: false,
);
const demoTech = Account(
  id: 99,
  name: 'يوسف عيسى',
  email: 'fanni@fanni.demo',
  password: 'fanni2026',
  isTech: true,
);

/// The signed-in user's own technician profile, used in technician mode.
const myTech = Technician(
  id: 99,
  name: 'يوسف عيسى',
  trade: Trade.electric,
  city: 'عمّان',
  district: 'طبربور',
  distanceKm: 0.5,
  rating: 4.7,
  reviewsCount: 2,
  years: 4,
  certLevel: 3,
  bio: 'كهربائي منازل. تمديدات وإنارة وصيانة.',
  works: [],
  reviews: [
    Review('سوسن', 5, 'شغل نظيف وإجا على الموعد.', 'قبل 4 أيام'),
    Review('عمر', 4, 'منيح، والسعر كان واضح من الأول.', 'قبل 3 أسابيع'),
  ],
);
