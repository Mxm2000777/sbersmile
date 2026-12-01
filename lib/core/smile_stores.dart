/// Подтверждённые магазины Якутска с оплатой улыбкой.
/// Добавляйте по записи на каждый адрес: точки появятся на карте автоматически.
/// Координаты можно скопировать из 2ГИС: latitude — широта, longitude — долгота.
const smileStores = <SmileStore>[
  // Пример структуры (это НЕ подтверждённый магазин):
  // SmileStore(
  //   id: 'store-1', // Уникальный идентификатор точки.
  //   name: 'Название магазина',
  //   address: 'Якутск, улица, дом',
  //   latitude: 62.0272,
  //   longitude: 129.7322,
  // ),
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
