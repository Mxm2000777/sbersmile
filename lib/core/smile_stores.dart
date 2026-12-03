/// Вымышленные магазины для демонстрации карты в Якутске.
const smileStores = <SmileStore>[
  SmileStore(
    id: 'demo-1',
    name: 'Мини-маркет «Север»',
    address: 'Центр · условное расположение',
    latitude: 62.0332,
    longitude: 129.7334,
  ),
  SmileStore(
    id: 'demo-2',
    name: 'Продукты «Рядом»',
    address: 'Центр · условное расположение',
    latitude: 62.0267,
    longitude: 129.7224,
  ),
  SmileStore(
    id: 'demo-3',
    name: 'Кофейня «Тёплый круг»',
    address: 'Площадь Ленина · условное расположение',
    latitude: 62.0281,
    longitude: 129.7358,
  ),
  SmileStore(
    id: 'demo-4',
    name: 'Пекарня «Утро»',
    address: 'Старый город · условное расположение',
    latitude: 62.0251,
    longitude: 129.7418,
  ),
  SmileStore(
    id: 'demo-5',
    name: 'Магазин «Лена»',
    address: 'Речной район · условное расположение',
    latitude: 62.0219,
    longitude: 129.7519,
  ),
  SmileStore(
    id: 'demo-6',
    name: 'Книжный «Белая ночь»',
    address: 'Речной район · условное расположение',
    latitude: 62.0323,
    longitude: 129.7507,
  ),
  SmileStore(
    id: 'demo-7',
    name: 'Магазин «Салю́т»',
    address: 'Промузел · условное расположение',
    latitude: 62.0402,
    longitude: 129.7419,
  ),
  SmileStore(
    id: 'demo-8',
    name: 'Цветы «Сияние»',
    address: 'Гагаринский округ · условное расположение',
    latitude: 62.0417,
    longitude: 129.7289,
  ),
  SmileStore(
    id: 'demo-9',
    name: 'Супермаркет «Семейный»',
    address: 'Гагаринский округ · условное расположение',
    latitude: 62.0370,
    longitude: 129.7192,
  ),
  SmileStore(
    id: 'demo-10',
    name: 'Чайная «Тёплый берег»',
    address: 'Район озера Сайсары · условное расположение',
    latitude: 62.0169,
    longitude: 129.7233,
  ),
  SmileStore(
    id: 'demo-11',
    name: 'Канцтовары «Лист»',
    address: 'Студгородок · условное расположение',
    latitude: 62.0194,
    longitude: 129.7114,
  ),
  SmileStore(
    id: 'demo-12',
    name: 'Маркет «Кедр»',
    address: 'Студгородок · условное расположение',
    latitude: 62.0269,
    longitude: 129.7090,
  ),
  SmileStore(
    id: 'demo-13',
    name: 'Зоомагазин «Лапы»',
    address: 'Район озера Талое · условное расположение',
    latitude: 62.0334,
    longitude: 129.7125,
  ),
  SmileStore(
    id: 'demo-14',
    name: 'Магазин «Уют»',
    address: 'Район озера Талое · условное расположение',
    latitude: 62.0242,
    longitude: 129.7302,
  ),
  SmileStore(
    id: 'demo-15',
    name: 'Пекарня «Зёрна»',
    address: 'Залог · условное расположение',
    latitude: 62.0205,
    longitude: 129.7374,
  ),
  SmileStore(
    id: 'demo-16',
    name: 'Магазин «Полка»',
    address: 'Промышленный округ · условное расположение',
    latitude: 62.0432,
    longitude: 129.7523,
  ),
];

class SmileStore {
  final String id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;

  const SmileStore({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
  }) : assert(id != ''),
       assert(name != ''),
       assert(address != ''),
       assert(latitude >= -90 && latitude <= 90),
       assert(longitude >= -180 && longitude <= 180);

  Map<String, Object> toJson() => {
    'id': id,
    'name': name,
    'address': address,
    'latitude': latitude,
    'longitude': longitude,
  };
}

const twoGisApiKey = String.fromEnvironment(
  'TWOGIS_API_KEY',
  defaultValue: 'b3be98bf-4702-435d-af6f-727ac25de945',
);
