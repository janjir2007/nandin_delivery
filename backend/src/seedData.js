// reference/demo.html-аас авсан демо өгөгдөл: P массив (бараа, үнэ, тайлбар), INF/DX (орц, тайлбар),
// OPZ/OPC (пицца, тахианы сонголт), AN (амьтны хэсгүүд), TS (Цагаан сар), team (ажилтан), AD0 (хаяг).
// image = demo-ийн зургийн түлхүүр (апп өөрийн asset-ээс зурна); админ upload хийвэл /uploads/... болно.

module.exports = {
  // Цагаан сарын урьдчилсан захиалгыг хүргэх өдрүүд (demo: 2/1–2/6, 2027 оны Цагаан сарын өмнө)
  settings: {
    tsFrom: '2027-02-01',
    tsTo: '2027-02-06',
  },
  categories: [
    {
      key: 'hot',
      name: 'Халуун хоол',
      sortOrder: 0
    },
    {
      key: 'frozen',
      name: 'Хөлдөөсөн хоол',
      sortOrder: 1
    },
    {
      key: 'raw',
      name: 'Шинэ мах',
      sortOrder: 2
    },
    {
      key: 'ts',
      name: 'Цагаан сар',
      sortOrder: 3
    }
  ],
  animals: [
    {
      key: 'cow',
      name: 'Үхэр',
      sortOrder: 0
    },
    {
      key: 'sheep',
      name: 'Хонь',
      sortOrder: 1
    },
    {
      key: 'chicken',
      name: 'Тахиа',
      sortOrder: 2
    },
    {
      key: 'pig',
      name: 'Гахай',
      sortOrder: 3
    }
  ],
  staff: [
    {
      code: 'D-01',
      name: 'Г. Болормаа',
      role: 'store',
      phone: '99110001',
      pin: '1234'
    },
    {
      code: 'K-01',
      name: 'Э. Бат-Эрдэнэ',
      role: 'courier',
      phone: '99110002',
      pin: '1234'
    },
    {
      code: 'K-02',
      name: 'Д. Ганзориг',
      role: 'courier',
      phone: '99110003',
      pin: '1234'
    }
  ],
  customer: {
    phone: '55501234',
    name: 'Санаа',
    points: 1200,
    addresses: [
      {
        label: 'Гэр',
        text: 'Хан-Уул, 15-р хороо, 24-р байр, 56 тоот',
        note: ''
      },
      {
        label: 'Ажил',
        text: 'Сүхбаатар, 1-р хороо, Оффис төв, 8 давхар',
        note: ''
      }
    ]
  },
  products: [
    {
      code: 'z1',
      name: 'Махан пицца',
      subtitle: 'Үхрийн мах, салами',
      price: 32900,
      image: 'pzm',
      description: 'Үхрийн мах, салами, моцарелла, улаан лоолийн соустай. Зузаан давхар махтай, 2–3 хүн иднэ.',
      ingredients: 'Гурил, үхрийн мах, салами, моцарелла, улаан лооль',
      sortOrder: 0,
      featured: true,
      category: 'hot',
      unit: 'piece',
      optionGroups: [
        {
          title: 'Хэмжээ',
          type: 'single',
          options: [
            {
              name: 'Жижиг',
              note: '25 см',
              priceDelta: -8000,
              isDefault: false
            },
            {
              name: 'Дунд',
              note: '30 см',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Том',
              note: '35 см',
              priceDelta: 10000,
              isDefault: false
            }
          ]
        },
        {
          title: 'Зах',
          type: 'single',
          options: [
            {
              name: 'Энгийн зах',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Нимгэн зах',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Бяслагтай зах',
              note: '',
              priceDelta: 5000,
              isDefault: false
            }
          ]
        },
        {
          title: 'Нэмэлт',
          type: 'multi',
          options: [
            {
              name: 'Бяслаг',
              note: '',
              priceDelta: 3000,
              isDefault: false
            },
            {
              name: 'Мах',
              note: '',
              priceDelta: 5000,
              isDefault: false
            },
            {
              name: 'Мөөг',
              note: '',
              priceDelta: 2000,
              isDefault: false
            },
            {
              name: 'Халапеньо',
              note: '',
              priceDelta: 2000,
              isDefault: false
            },
            {
              name: 'Оливк',
              note: '',
              priceDelta: 2000,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'z2',
      name: 'Пепперони пицца',
      subtitle: 'Пепперони, моцарелла',
      price: 29900,
      image: 'pzp',
      description: 'Шаржигнасан пепперони, сунадаг моцареллатай. Хүүхдүүдийн хамгийн дуртай нь.',
      ingredients: 'Гурил, пепперони, моцарелла, улаан лооль',
      sortOrder: 1,
      featured: false,
      category: 'hot',
      unit: 'piece',
      optionGroups: [
        {
          title: 'Хэмжээ',
          type: 'single',
          options: [
            {
              name: 'Жижиг',
              note: '25 см',
              priceDelta: -8000,
              isDefault: false
            },
            {
              name: 'Дунд',
              note: '30 см',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Том',
              note: '35 см',
              priceDelta: 10000,
              isDefault: false
            }
          ]
        },
        {
          title: 'Зах',
          type: 'single',
          options: [
            {
              name: 'Энгийн зах',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Нимгэн зах',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Бяслагтай зах',
              note: '',
              priceDelta: 5000,
              isDefault: false
            }
          ]
        },
        {
          title: 'Нэмэлт',
          type: 'multi',
          options: [
            {
              name: 'Бяслаг',
              note: '',
              priceDelta: 3000,
              isDefault: false
            },
            {
              name: 'Мах',
              note: '',
              priceDelta: 5000,
              isDefault: false
            },
            {
              name: 'Мөөг',
              note: '',
              priceDelta: 2000,
              isDefault: false
            },
            {
              name: 'Халапеньо',
              note: '',
              priceDelta: 2000,
              isDefault: false
            },
            {
              name: 'Оливк',
              note: '',
              priceDelta: 2000,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'z3',
      name: 'Тахиатай пицца',
      subtitle: 'Тахиа, эрдэнэ шиш',
      price: 28900,
      image: 'pzc',
      description: 'Шарсан тахианы цээж, эрдэнэ шиш, бяслаг, цөцгийтэй соус.',
      ingredients: 'Гурил, тахиа, эрдэнэ шиш, бяслаг, цөцгий',
      sortOrder: 2,
      featured: false,
      category: 'hot',
      unit: 'piece',
      optionGroups: [
        {
          title: 'Хэмжээ',
          type: 'single',
          options: [
            {
              name: 'Жижиг',
              note: '25 см',
              priceDelta: -8000,
              isDefault: false
            },
            {
              name: 'Дунд',
              note: '30 см',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Том',
              note: '35 см',
              priceDelta: 10000,
              isDefault: false
            }
          ]
        },
        {
          title: 'Зах',
          type: 'single',
          options: [
            {
              name: 'Энгийн зах',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Нимгэн зах',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Бяслагтай зах',
              note: '',
              priceDelta: 5000,
              isDefault: false
            }
          ]
        },
        {
          title: 'Нэмэлт',
          type: 'multi',
          options: [
            {
              name: 'Бяслаг',
              note: '',
              priceDelta: 3000,
              isDefault: false
            },
            {
              name: 'Мах',
              note: '',
              priceDelta: 5000,
              isDefault: false
            },
            {
              name: 'Мөөг',
              note: '',
              priceDelta: 2000,
              isDefault: false
            },
            {
              name: 'Халапеньо',
              note: '',
              priceDelta: 2000,
              isDefault: false
            },
            {
              name: 'Оливк',
              note: '',
              priceDelta: 2000,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'z4',
      name: 'Дөрвөн бяслагтай пицца',
      subtitle: 'Махгүй',
      price: 30900,
      image: 'pzb',
      description: 'Моцарелла, чеддер, пармезан, цөцгийн бяслаг. Махгүй.',
      ingredients: 'Гурил, дөрвөн төрлийн бяслаг, цөцгий',
      sortOrder: 3,
      featured: false,
      category: 'hot',
      unit: 'piece',
      optionGroups: [
        {
          title: 'Хэмжээ',
          type: 'single',
          options: [
            {
              name: 'Жижиг',
              note: '25 см',
              priceDelta: -8000,
              isDefault: false
            },
            {
              name: 'Дунд',
              note: '30 см',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Том',
              note: '35 см',
              priceDelta: 10000,
              isDefault: false
            }
          ]
        },
        {
          title: 'Зах',
          type: 'single',
          options: [
            {
              name: 'Энгийн зах',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Нимгэн зах',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Бяслагтай зах',
              note: '',
              priceDelta: 5000,
              isDefault: false
            }
          ]
        },
        {
          title: 'Нэмэлт',
          type: 'multi',
          options: [
            {
              name: 'Бяслаг',
              note: '',
              priceDelta: 3000,
              isDefault: false
            },
            {
              name: 'Мах',
              note: '',
              priceDelta: 5000,
              isDefault: false
            },
            {
              name: 'Мөөг',
              note: '',
              priceDelta: 2000,
              isDefault: false
            },
            {
              name: 'Халапеньо',
              note: '',
              priceDelta: 2000,
              isDefault: false
            },
            {
              name: 'Оливк',
              note: '',
              priceDelta: 2000,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'z5',
      name: 'Гавай пицца',
      subtitle: 'Хиам, хан боргоцой',
      price: 29900,
      image: 'pzh',
      description: 'Амтлаг хан боргоцой, утсан хиам, моцареллатай. Амтлаг, давслаг хослол.',
      ingredients: 'Гурил, хиам, хан боргоцой, моцарелла',
      sortOrder: 4,
      featured: false,
      category: 'hot',
      unit: 'piece',
      optionGroups: [
        {
          title: 'Хэмжээ',
          type: 'single',
          options: [
            {
              name: 'Жижиг',
              note: '25 см',
              priceDelta: -8000,
              isDefault: false
            },
            {
              name: 'Дунд',
              note: '30 см',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Том',
              note: '35 см',
              priceDelta: 10000,
              isDefault: false
            }
          ]
        },
        {
          title: 'Зах',
          type: 'single',
          options: [
            {
              name: 'Энгийн зах',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Нимгэн зах',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Бяслагтай зах',
              note: '',
              priceDelta: 5000,
              isDefault: false
            }
          ]
        },
        {
          title: 'Нэмэлт',
          type: 'multi',
          options: [
            {
              name: 'Бяслаг',
              note: '',
              priceDelta: 3000,
              isDefault: false
            },
            {
              name: 'Мах',
              note: '',
              priceDelta: 5000,
              isDefault: false
            },
            {
              name: 'Мөөг',
              note: '',
              priceDelta: 2000,
              isDefault: false
            },
            {
              name: 'Халапеньо',
              note: '',
              priceDelta: 2000,
              isDefault: false
            },
            {
              name: 'Оливк',
              note: '',
              priceDelta: 2000,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'z6',
      name: 'Мөөгтэй пицца',
      subtitle: 'Мөөг, цөцгийн соус',
      price: 28900,
      image: 'pzu',
      description: 'Шарсан мөөг, цөцгийн соус, моцарелла, сармистай.',
      ingredients: 'Гурил, мөөг, цөцгий, моцарелла, сармис',
      sortOrder: 5,
      featured: false,
      category: 'hot',
      unit: 'piece',
      optionGroups: [
        {
          title: 'Хэмжээ',
          type: 'single',
          options: [
            {
              name: 'Жижиг',
              note: '25 см',
              priceDelta: -8000,
              isDefault: false
            },
            {
              name: 'Дунд',
              note: '30 см',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Том',
              note: '35 см',
              priceDelta: 10000,
              isDefault: false
            }
          ]
        },
        {
          title: 'Зах',
          type: 'single',
          options: [
            {
              name: 'Энгийн зах',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Нимгэн зах',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Бяслагтай зах',
              note: '',
              priceDelta: 5000,
              isDefault: false
            }
          ]
        },
        {
          title: 'Нэмэлт',
          type: 'multi',
          options: [
            {
              name: 'Бяслаг',
              note: '',
              priceDelta: 3000,
              isDefault: false
            },
            {
              name: 'Мах',
              note: '',
              priceDelta: 5000,
              isDefault: false
            },
            {
              name: 'Мөөг',
              note: '',
              priceDelta: 2000,
              isDefault: false
            },
            {
              name: 'Халапеньо',
              note: '',
              priceDelta: 2000,
              isDefault: false
            },
            {
              name: 'Оливк',
              note: '',
              priceDelta: 2000,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'z7',
      name: 'Барбекю тахиатай пицца',
      subtitle: 'Тахиа, сонгино, BBQ',
      price: 31900,
      image: 'pzq',
      description: 'Утаат барбекю соус, шарсан тахиа, улаан сонгинотой.',
      ingredients: 'Гурил, тахиа, сонгино, барбекю соус, моцарелла',
      sortOrder: 6,
      featured: false,
      category: 'hot',
      unit: 'piece',
      optionGroups: [
        {
          title: 'Хэмжээ',
          type: 'single',
          options: [
            {
              name: 'Жижиг',
              note: '25 см',
              priceDelta: -8000,
              isDefault: false
            },
            {
              name: 'Дунд',
              note: '30 см',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Том',
              note: '35 см',
              priceDelta: 10000,
              isDefault: false
            }
          ]
        },
        {
          title: 'Зах',
          type: 'single',
          options: [
            {
              name: 'Энгийн зах',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Нимгэн зах',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Бяслагтай зах',
              note: '',
              priceDelta: 5000,
              isDefault: false
            }
          ]
        },
        {
          title: 'Нэмэлт',
          type: 'multi',
          options: [
            {
              name: 'Бяслаг',
              note: '',
              priceDelta: 3000,
              isDefault: false
            },
            {
              name: 'Мах',
              note: '',
              priceDelta: 5000,
              isDefault: false
            },
            {
              name: 'Мөөг',
              note: '',
              priceDelta: 2000,
              isDefault: false
            },
            {
              name: 'Халапеньо',
              note: '',
              priceDelta: 2000,
              isDefault: false
            },
            {
              name: 'Оливк',
              note: '',
              priceDelta: 2000,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'z8',
      name: 'Ногоотой пицца',
      subtitle: 'Махгүй',
      price: 26900,
      image: 'pzg',
      description: 'Чинжүү, улаан лооль, оливк, мөөгтэй хөнгөн пицца.',
      ingredients: 'Гурил, чинжүү, улаан лооль, оливк, мөөг, моцарелла',
      sortOrder: 7,
      featured: false,
      category: 'hot',
      unit: 'piece',
      optionGroups: [
        {
          title: 'Хэмжээ',
          type: 'single',
          options: [
            {
              name: 'Жижиг',
              note: '25 см',
              priceDelta: -8000,
              isDefault: false
            },
            {
              name: 'Дунд',
              note: '30 см',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Том',
              note: '35 см',
              priceDelta: 10000,
              isDefault: false
            }
          ]
        },
        {
          title: 'Зах',
          type: 'single',
          options: [
            {
              name: 'Энгийн зах',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Нимгэн зах',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Бяслагтай зах',
              note: '',
              priceDelta: 5000,
              isDefault: false
            }
          ]
        },
        {
          title: 'Нэмэлт',
          type: 'multi',
          options: [
            {
              name: 'Бяслаг',
              note: '',
              priceDelta: 3000,
              isDefault: false
            },
            {
              name: 'Мах',
              note: '',
              priceDelta: 5000,
              isDefault: false
            },
            {
              name: 'Мөөг',
              note: '',
              priceDelta: 2000,
              isDefault: false
            },
            {
              name: 'Халапеньо',
              note: '',
              priceDelta: 2000,
              isDefault: false
            },
            {
              name: 'Оливк',
              note: '',
              priceDelta: 2000,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'c1',
      name: 'Шарсан тахиа',
      subtitle: 'Шаржигнуур, ястай',
      price: 27900,
      image: 'fchi',
      description: 'Гаднаа шаржигнасан, дотроо шүүслэг. Амтлагчтай гурилаар бүрсэн.',
      ingredients: 'Тахиа, гурил, өндөг, амтлагч, тос',
      sortOrder: 8,
      featured: true,
      category: 'hot',
      unit: 'piece',
      optionGroups: [
        {
          title: 'Хэдийг авах вэ?',
          type: 'single',
          options: [
            {
              name: '6 хэсэг',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: '9 хэсэг',
              note: '',
              priceDelta: 12000,
              isDefault: false
            },
            {
              name: '12 хэсэг',
              note: '',
              priceDelta: 22000,
              isDefault: false
            }
          ]
        },
        {
          title: 'Амт',
          type: 'single',
          options: [
            {
              name: 'Энгийн',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Халуун ногоотой',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Зөгийн балтай',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        },
        {
          title: 'Соус нэмэх',
          type: 'multi',
          options: [
            {
              name: 'Сармистай',
              note: '',
              priceDelta: 1500,
              isDefault: false
            },
            {
              name: 'Барбекю',
              note: '',
              priceDelta: 1500,
              isDefault: false
            },
            {
              name: 'Бяслагтай',
              note: '',
              priceDelta: 1500,
              isDefault: false
            },
            {
              name: 'Халуун чинжүүтэй',
              note: '',
              priceDelta: 1500,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'c2',
      name: 'Халуун ногоотой мөч',
      subtitle: 'Чинжүүтэй соустай',
      price: 24900,
      image: 'fwin',
      description: 'Чинжүү, зөгийн балтай соусанд хольж шарсан.',
      ingredients: 'Тахианы мөч, чинжүү, зөгийн бал, шар буурцагны соус',
      sortOrder: 9,
      featured: false,
      category: 'hot',
      unit: 'piece',
      optionGroups: [
        {
          title: 'Хэдийг авах вэ?',
          type: 'single',
          options: [
            {
              name: '8 ширхэг',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: '12 ширхэг',
              note: '',
              priceDelta: 11000,
              isDefault: false
            },
            {
              name: '16 ширхэг',
              note: '',
              priceDelta: 21000,
              isDefault: false
            }
          ]
        },
        {
          title: 'Хэр халуун?',
          type: 'single',
          options: [
            {
              name: 'Зөөлөн',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Дунд',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Маш халуун',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        },
        {
          title: 'Соус нэмэх',
          type: 'multi',
          options: [
            {
              name: 'Сармистай',
              note: '',
              priceDelta: 1500,
              isDefault: false
            },
            {
              name: 'Барбекю',
              note: '',
              priceDelta: 1500,
              isDefault: false
            },
            {
              name: 'Бяслагтай',
              note: '',
              priceDelta: 1500,
              isDefault: false
            },
            {
              name: 'Халуун чинжүүтэй',
              note: '',
              priceDelta: 1500,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'c4',
      name: 'Тахиатай бургер',
      subtitle: 'Бяслаг, салаттай',
      price: 17500,
      image: 'burg',
      description: 'Шаржигнуур тахианы цээж, бяслаг, шинэ ногоо, зөөлөн талхтай.',
      ingredients: 'Талх, тахиа, бяслаг, салат, майонез',
      sortOrder: 10,
      featured: false,
      category: 'hot',
      unit: 'piece',
      optionGroups: [
        {
          title: 'Багц',
          type: 'single',
          options: [
            {
              name: 'Дан',
              note: 'Бургер',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Төмстэй',
              note: 'Жижиг төмс',
              priceDelta: 4000,
              isDefault: false
            },
            {
              name: 'Сет',
              note: 'Төмс, ундаа',
              priceDelta: 7000,
              isDefault: false
            }
          ]
        },
        {
          title: 'Амт',
          type: 'single',
          options: [
            {
              name: 'Энгийн',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Халуун ногоотой',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        },
        {
          title: 'Нэмэлт',
          type: 'multi',
          options: [
            {
              name: 'Давхар мах',
              note: '',
              priceDelta: 6000,
              isDefault: false
            },
            {
              name: 'Бяслаг',
              note: '',
              priceDelta: 2000,
              isDefault: false
            },
            {
              name: 'Өндөг',
              note: '',
              priceDelta: 1500,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'c5',
      name: 'Тахианы наггетс',
      subtitle: 'Ясгүй, соустай',
      price: 15000,
      image: 'nugg',
      description: 'Ясгүй цээж махан наггетс. Хүүхдэд идэхэд эвтэйхэн.',
      ingredients: 'Тахианы цээж, гурил, өндөг, тос',
      sortOrder: 11,
      featured: false,
      category: 'hot',
      unit: 'piece',
      optionGroups: [
        {
          title: 'Хэдийг авах вэ?',
          type: 'single',
          options: [
            {
              name: '10 ширхэг',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: '15 ширхэг',
              note: '',
              priceDelta: 6500,
              isDefault: false
            },
            {
              name: '20 ширхэг',
              note: '',
              priceDelta: 12000,
              isDefault: false
            }
          ]
        },
        {
          title: 'Соус нэмэх',
          type: 'multi',
          options: [
            {
              name: 'Сармистай',
              note: '',
              priceDelta: 1500,
              isDefault: false
            },
            {
              name: 'Барбекю',
              note: '',
              priceDelta: 1500,
              isDefault: false
            },
            {
              name: 'Бяслагтай',
              note: '',
              priceDelta: 1500,
              isDefault: false
            },
            {
              name: 'Халуун чинжүүтэй',
              note: '',
              priceDelta: 1500,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'c6',
      name: 'Тахианы стрипс',
      subtitle: 'Ясгүй, урт зүсэм',
      price: 18900,
      image: 'strip',
      description: 'Цээж махыг уртаар зүсэж, шаржигнуур гурилаар бүрж шарсан.',
      ingredients: 'Тахианы цээж, гурил, өндөг, амтлагч',
      sortOrder: 12,
      featured: false,
      category: 'hot',
      unit: 'piece',
      optionGroups: [
        {
          title: 'Хэдийг авах вэ?',
          type: 'single',
          options: [
            {
              name: '5 ширхэг',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: '8 ширхэг',
              note: '',
              priceDelta: 9500,
              isDefault: false
            },
            {
              name: '12 ширхэг',
              note: '',
              priceDelta: 21000,
              isDefault: false
            }
          ]
        },
        {
          title: 'Амт',
          type: 'single',
          options: [
            {
              name: 'Энгийн',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Халуун ногоотой',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Зөгийн балтай',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        },
        {
          title: 'Соус нэмэх',
          type: 'multi',
          options: [
            {
              name: 'Сармистай',
              note: '',
              priceDelta: 1500,
              isDefault: false
            },
            {
              name: 'Барбекю',
              note: '',
              priceDelta: 1500,
              isDefault: false
            },
            {
              name: 'Бяслагтай',
              note: '',
              priceDelta: 1500,
              isDefault: false
            },
            {
              name: 'Халуун чинжүүтэй',
              note: '',
              priceDelta: 1500,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'c3',
      name: 'Бүтэн шарсан тахиа',
      subtitle: '1 бүтэн, 3–4 хүн',
      price: 35900,
      image: 'roast',
      description: 'Зууханд удаан шарсан бүтэн тахиа, ногоотой.',
      ingredients: 'Бүтэн тахиа, сармис, амтлагч, ногоо',
      sortOrder: 13,
      featured: false,
      category: 'hot',
      unit: 'piece',
      optionGroups: [
        {
          title: 'Амт',
          type: 'single',
          options: [
            {
              name: 'Энгийн',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Халуун ногоотой',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Зөгийн балтай',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        },
        {
          title: 'Соус нэмэх',
          type: 'multi',
          options: [
            {
              name: 'Сармистай',
              note: '',
              priceDelta: 1500,
              isDefault: false
            },
            {
              name: 'Барбекю',
              note: '',
              priceDelta: 1500,
              isDefault: false
            },
            {
              name: 'Бяслагтай',
              note: '',
              priceDelta: 1500,
              isDefault: false
            },
            {
              name: 'Халуун чинжүүтэй',
              note: '',
              priceDelta: 1500,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'c8',
      name: 'Гэр бүлийн багц',
      subtitle: '12 хэсэг, төмс, ундаа',
      price: 54900,
      image: 'bckt',
      description: '12 хэсэг шарсан тахиа, том шарсан төмс, 1.5 л ундаа. 4–5 хүнд хүрэлцэнэ.',
      ingredients: 'Тахиа, гурил, өндөг, төмс, тос',
      sortOrder: 14,
      featured: false,
      category: 'hot',
      unit: 'piece',
      optionGroups: [
        {
          title: 'Амт',
          type: 'single',
          options: [
            {
              name: 'Энгийн',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Халуун ногоотой',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Зөгийн балтай',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        },
        {
          title: 'Соус нэмэх',
          type: 'multi',
          options: [
            {
              name: 'Сармистай',
              note: '',
              priceDelta: 1500,
              isDefault: false
            },
            {
              name: 'Барбекю',
              note: '',
              priceDelta: 1500,
              isDefault: false
            },
            {
              name: 'Бяслагтай',
              note: '',
              priceDelta: 1500,
              isDefault: false
            },
            {
              name: 'Халуун чинжүүтэй',
              note: '',
              priceDelta: 1500,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'p6',
      name: 'Үхрийн махтай бууз',
      subtitle: '1, 2, 5 кг уут',
      price: 26000,
      image: 'fbuuz',
      description: 'Чимхээд шууд хөлдөөсөн үхрийн бууз. Гэрт хөлдүүгээр нь жигнэнэ.',
      ingredients: 'Үхрийн мах, гурил, сонгино, сармис',
      sortOrder: 15,
      featured: true,
      category: 'frozen',
      unit: 'pack',
      piecesPerKg: 28.889,
      optionGroups: []
    },
    {
      code: 'p7',
      name: 'Хонины махтай банш',
      subtitle: '1, 2, 5 кг уут',
      price: 24000,
      image: 'fbansh',
      description: 'Жижиг, нимгэн гурилтай банш. Шөл, цайнд хийхэд бэлэн.',
      ingredients: 'Хонины мах, гурил, сонгино',
      sortOrder: 16,
      featured: false,
      category: 'frozen',
      unit: 'pack',
      piecesPerKg: 80,
      optionGroups: []
    },
    {
      code: 'p8',
      name: 'Үхрийн гол махан стейк',
      subtitle: 'Шарахад',
      price: 39900,
      image: 'loin',
      description: 'Нурууны дотор талын хамгийн зөөлөн, ясгүй мах. Хайруулын тавган дээр хоёр талыг нь хурдан шарна.',
      ingredients: '',
      sortOrder: 17,
      featured: true,
      category: 'raw',
      unit: 'kg',
      animal: 'cow',
      cut: 'Стейк',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Бүхлээр',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хэрчсэн',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Татсан',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'p9',
      name: 'Үхрийн гуяны цул',
      subtitle: 'Шөл, хуурганд',
      price: 23900,
      image: 'loin',
      description: 'Гуяны ясгүй цул мах. Хуурга, шөл, цуйванд тохиромжтой.',
      ingredients: '',
      sortOrder: 18,
      featured: false,
      category: 'raw',
      unit: 'kg',
      animal: 'cow',
      cut: 'Гуя',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Бүхлээр',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хэрчсэн',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Татсан',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'p10',
      name: 'Хонины хавирга, рагу',
      subtitle: 'Чанах, шөлөнд',
      price: 19900,
      image: 'ribs',
      description: 'Ястай хавирга, рагуд хэрчсэн. Чанах, шөл, рагуд тохирно.',
      ingredients: '',
      sortOrder: 19,
      featured: false,
      category: 'raw',
      unit: 'kg',
      animal: 'sheep',
      cut: 'Хавирга',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Бүхлээр',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хэрчсэн',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'p11',
      name: 'Үхрийн машин мах',
      subtitle: 'Бууз, хуушуур, котлетонд',
      price: 24900,
      image: 'mince',
      description: 'Машинд татсан үхрийн мах. Бууз, хуушуур, котлетонд шууд хэрэглэнэ.',
      ingredients: '',
      sortOrder: 20,
      featured: false,
      category: 'raw',
      unit: 'kg',
      animal: 'cow',
      cut: 'Машин мах',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Том нүдтэй',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Жижиг нүдтэй',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'p13',
      name: 'Үхрийн хавирга',
      subtitle: 'Шөл, шарахад',
      price: 22900,
      image: 'ribs',
      description: 'Өөх мах нь үелсэн үхрийн хавирга. Удаан чанах, жигнэхэд зөөлөн болно.',
      ingredients: '',
      sortOrder: 21,
      featured: false,
      category: 'raw',
      unit: 'kg',
      animal: 'cow',
      cut: 'Хавирга',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Бүхлээр',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хэрчсэн',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'p14',
      name: 'Үхрийн хааны цул',
      subtitle: 'Шөл, хуурганд',
      price: 21900,
      image: 'loin',
      description: 'Урд хөлний ясгүй цул мах. Шөл, гуляш зэрэг удаан болгодог хоолонд тохирно.',
      ingredients: '',
      sortOrder: 22,
      featured: false,
      category: 'raw',
      unit: 'kg',
      animal: 'cow',
      cut: 'Хаа',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Бүхлээр',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хэрчсэн',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Татсан',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'p15',
      name: 'Үхрийн өвчүүний цул',
      subtitle: 'Чанах, жигнэх',
      price: 20900,
      image: 'loin',
      description: 'Өвчүүний ясгүй цул хэсэг. Чанах, жигнэхэд зөөлөн.',
      ingredients: '',
      sortOrder: 23,
      featured: false,
      category: 'raw',
      unit: 'kg',
      animal: 'cow',
      cut: 'Өвчүү',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Бүхлээр',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хэрчсэн',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Татсан',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 's1',
      name: 'Хонины хааны цул',
      subtitle: 'Шөл, чанах',
      price: 18900,
      image: 'loin',
      description: 'Урд хөлний ясгүй цул мах. Шөл, хуурганд тохирно.',
      ingredients: '',
      sortOrder: 24,
      featured: false,
      category: 'raw',
      unit: 'kg',
      animal: 'sheep',
      cut: 'Хаа',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Бүхлээр',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хэрчсэн',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Татсан',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 's2',
      name: 'Хонины нурууны стейк',
      subtitle: 'Шарахад',
      price: 24900,
      image: 'pchop',
      description: 'Нурууны ястай зузаан зүсэм. Хайруулын тавган дээр шарна.',
      ingredients: '',
      sortOrder: 25,
      featured: false,
      category: 'raw',
      unit: 'kg',
      animal: 'sheep',
      cut: 'Нуруу',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Бүхлээр',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хэрчсэн',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Татсан',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 's5',
      name: 'Хонины гуяны чөмөгтэй стейк',
      subtitle: 'Шарах, жигнэх',
      price: 23900,
      image: 'steak',
      description: 'Гуяыг чөмөгтэй нь зузаан зүсэв. Зууханд шарахад шүүслэг.',
      ingredients: '',
      sortOrder: 26,
      featured: false,
      category: 'raw',
      unit: 'kg',
      animal: 'sheep',
      cut: 'Гуяны чөмөгтэй стейк',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Бүхлээр',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хэрчсэн',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Татсан',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 's6',
      name: 'Хонины толгой',
      subtitle: 'Чанах',
      price: 15000,
      image: 'shead',
      description: 'Цэвэрлэж, үсийг нь хуйхалсан толгой. Чанаж иднэ.',
      ingredients: '',
      sortOrder: 27,
      featured: false,
      category: 'raw',
      unit: 'kg',
      animal: 'sheep',
      cut: 'Толгой',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Бүхлээр',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хэрчсэн',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Татсан',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 's7',
      name: 'Хонины сүүл',
      subtitle: 'Чанах',
      price: 16900,
      image: 'tail',
      description: 'Шар өөхтэй сүүл. Чанаж, өөхийг нь бууз, банштай хольж болно.',
      ingredients: '',
      sortOrder: 28,
      featured: false,
      category: 'raw',
      unit: 'kg',
      animal: 'sheep',
      cut: 'Сүүл',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Бүхлээр',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хэрчсэн',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Татсан',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 's8',
      name: 'Хонины годон',
      subtitle: 'Чанах',
      price: 12900,
      image: 'godon',
      description: 'Цэвэрлэсэн годон. Чанаж иднэ.',
      ingredients: '',
      sortOrder: 29,
      featured: false,
      category: 'raw',
      unit: 'kg',
      animal: 'sheep',
      cut: 'Годон',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Бүхлээр',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хэрчсэн',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Татсан',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 's3',
      name: 'Хонины гуяны цул',
      subtitle: 'Жигнэх, шарах',
      price: 20900,
      image: 'leg',
      description: 'Гуяны ясгүй цул мах. Зууханд шарах, хуурахад тохиромжтой.',
      ingredients: '',
      sortOrder: 30,
      featured: false,
      category: 'raw',
      unit: 'kg',
      animal: 'sheep',
      cut: 'Гуя',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Бүхлээр',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хэрчсэн',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Татсан',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 's4',
      name: 'Хонины өвчүү',
      subtitle: 'Чанах',
      price: 17900,
      image: 'belly',
      description: 'Өөх, мах ээлжилсэн хэсэг. Давстай усанд чанаад халуунаар нь иднэ.',
      ingredients: '',
      sortOrder: 31,
      featured: false,
      category: 'raw',
      unit: 'kg',
      animal: 'sheep',
      cut: 'Өвчүү',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Бүхлээр',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хэрчсэн',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Татсан',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 't1',
      name: 'Тахианы цээж',
      subtitle: 'Шарах, салатанд',
      price: 17900,
      image: 'breast',
      description: 'Ясгүй, арьсгүй цээж мах. Уураг ихтэй, салат, хуурганд тохирно.',
      ingredients: '',
      sortOrder: 32,
      featured: false,
      category: 'raw',
      unit: 'kg',
      animal: 'chicken',
      cut: 'Цээж',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Бүхлээр',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хэрчсэн',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Татсан',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 't2',
      name: 'Тахианы нуруугүй гуя',
      subtitle: 'Шарах, жигнэх',
      price: 15900,
      image: 'drum',
      description: 'Нурууны ясгүй, шүүслэг гуя. Зууханд шарах, шөл чанахад тохиромжтой.',
      ingredients: '',
      sortOrder: 33,
      featured: false,
      category: 'raw',
      unit: 'kg',
      animal: 'chicken',
      cut: 'Гуя',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Бүхлээр',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хэрчсэн',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 't3',
      name: 'Тахианы мөч',
      subtitle: 'Шарах',
      price: 14900,
      image: 'wing',
      description: 'Шарахад арьс нь шаржигнадаг мөч. Зөгийн бал, чинжүүтэй соустай сайхан.',
      ingredients: '',
      sortOrder: 34,
      featured: false,
      category: 'raw',
      unit: 'kg',
      animal: 'chicken',
      cut: 'Мөч',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Бүхлээр',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хэрчсэн',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 't4',
      name: 'Тахианы гуяны цул',
      subtitle: 'Шарах, хуурганд',
      price: 18900,
      image: 'thigh',
      description: 'Ясгүй гуяны мах. Цээж махнаас шүүслэг, хуурга, шарсан хоолонд тохирно.',
      ingredients: '',
      sortOrder: 35,
      featured: false,
      category: 'raw',
      unit: 'kg',
      animal: 'chicken',
      cut: 'Гуяны цул',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Бүхлээр',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хэрчсэн',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Татсан',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'g1',
      name: 'Гахайн хүзүүний мах',
      subtitle: 'Шорлог, шарах',
      price: 19900,
      image: 'pork',
      description: 'Хүзүүний мах, өөх нь жигд тархсан. Шорлогонд хамгийн шүүслэг нь.',
      ingredients: '',
      sortOrder: 36,
      featured: false,
      category: 'raw',
      unit: 'kg',
      animal: 'pig',
      cut: 'Хүзүү',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Бүхлээр',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хэрчсэн',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Татсан',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'g2',
      name: 'Гахайн цоройны мах',
      subtitle: 'Шарах, хуурганд',
      price: 22900,
      image: 'pchop',
      description: 'Нурууны дагуух зөөлөн цорой мах. Шарах, хуурахад тохиромжтой.',
      ingredients: '',
      sortOrder: 37,
      featured: false,
      category: 'raw',
      unit: 'kg',
      animal: 'pig',
      cut: 'Цорой',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Бүхлээр',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хэрчсэн',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Татсан',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'g3',
      name: 'Гахайн хавирга',
      subtitle: 'Шарах, жигнэх',
      price: 21900,
      image: 'pribs',
      description: 'Ястай хавирга. Удаан жигнээд соустай шарахад яснаасаа амархан салдаг.',
      ingredients: '',
      sortOrder: 38,
      featured: false,
      category: 'raw',
      unit: 'kg',
      animal: 'pig',
      cut: 'Хавирга',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Бүхлээр',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хэрчсэн',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'g5',
      name: 'Гахайн гуяны цул',
      subtitle: 'Шарах, жигнэх',
      price: 17900,
      image: 'pork',
      description: 'Өөх багатай цул мах. Хуурга, жигнэмэгт тохирно.',
      ingredients: '',
      sortOrder: 39,
      featured: false,
      category: 'raw',
      unit: 'kg',
      animal: 'pig',
      cut: 'Гуя',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Бүхлээр',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хэрчсэн',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Татсан',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'p12',
      name: 'Адууны мах',
      subtitle: 'Чанах, борцлох',
      price: 18900,
      image: 'horse',
      description: 'Ясгүй адууны мах, шар өөхтэй. Чанах, борцлох, хуурахад тохирно.',
      ingredients: '',
      sortOrder: 40,
      featured: false,
      category: 'raw',
      unit: 'kg',
      animal: null,
      cut: 'Адуу',
      optionGroups: [
        {
          title: 'Яаж бэлдэх вэ?',
          type: 'single',
          options: [
            {
              name: 'Бүхлээр',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хэрчсэн',
              note: '',
              priceDelta: 0,
              isDefault: false
            },
            {
              name: 'Татсан',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'uuts0',
      name: 'Хонины ууц, жижиг',
      subtitle: '8–10 кг, 5–8 хүн',
      price: 350000,
      image: 'uuts',
      description: 'Өвлийн тарган хонины бүтэн ууц. Сүүлтэй нь цэвэрлэж, баярын ширээнд тавихад бэлэн болгоно.',
      ingredients: '',
      category: 'ts',
      unit: 'piece',
      sortOrder: 100,
      featured: false,
      optionGroups: [
        {
          title: 'Бэлтгэл',
          type: 'single',
          options: [
            {
              name: 'Түүхий',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Чанасан',
              note: '',
              priceDelta: 50000,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'uuts1',
      name: 'Хонины ууц, дунд',
      subtitle: '11–13 кг, 8–12 хүн',
      price: 480000,
      image: 'uuts',
      description: 'Өвлийн тарган хонины бүтэн ууц. Сүүлтэй нь цэвэрлэж, баярын ширээнд тавихад бэлэн болгоно.',
      ingredients: '',
      category: 'ts',
      unit: 'piece',
      sortOrder: 101,
      featured: false,
      optionGroups: [
        {
          title: 'Бэлтгэл',
          type: 'single',
          options: [
            {
              name: 'Түүхий',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Чанасан',
              note: '',
              priceDelta: 50000,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'uuts2',
      name: 'Хонины ууц, том',
      subtitle: '14–17 кг, 12-оос олон хүн',
      price: 650000,
      image: 'uuts',
      description: 'Өвлийн тарган хонины бүтэн ууц. Сүүлтэй нь цэвэрлэж, баярын ширээнд тавихад бэлэн болгоно.',
      ingredients: '',
      category: 'ts',
      unit: 'piece',
      sortOrder: 102,
      featured: false,
      optionGroups: [
        {
          title: 'Бэлтгэл',
          type: 'single',
          options: [
            {
              name: 'Түүхий',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Чанасан',
              note: '',
              priceDelta: 50000,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'uvch0',
      name: 'Үхрийн өвчүү, жижиг',
      subtitle: '15–18 кг',
      price: 380000,
      image: 'uvch',
      description: 'Үхрийн бүтэн өвчүү, хавирганы хэсэгтэй. Өөх мах нь тэнцүү тул чанахад зөөлөн, шөл нь амттай.',
      ingredients: '',
      category: 'ts',
      unit: 'piece',
      sortOrder: 103,
      featured: false,
      optionGroups: [
        {
          title: 'Бэлтгэл',
          type: 'single',
          options: [
            {
              name: 'Түүхий',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Чанасан',
              note: '',
              priceDelta: 60000,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'uvch1',
      name: 'Үхрийн өвчүү, дунд',
      subtitle: '19–22 кг',
      price: 460000,
      image: 'uvch',
      description: 'Үхрийн бүтэн өвчүү, хавирганы хэсэгтэй. Өөх мах нь тэнцүү тул чанахад зөөлөн, шөл нь амттай.',
      ingredients: '',
      category: 'ts',
      unit: 'piece',
      sortOrder: 104,
      featured: false,
      optionGroups: [
        {
          title: 'Бэлтгэл',
          type: 'single',
          options: [
            {
              name: 'Түүхий',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Чанасан',
              note: '',
              priceDelta: 60000,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'uvch2',
      name: 'Үхрийн өвчүү, том',
      subtitle: '23–27 кг',
      price: 560000,
      image: 'uvch',
      description: 'Үхрийн бүтэн өвчүү, хавирганы хэсэгтэй. Өөх мах нь тэнцүү тул чанахад зөөлөн, шөл нь амттай.',
      ingredients: '',
      category: 'ts',
      unit: 'piece',
      sortOrder: 105,
      featured: false,
      optionGroups: [
        {
          title: 'Бэлтгэл',
          type: 'single',
          options: [
            {
              name: 'Түүхий',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Чанасан',
              note: '',
              priceDelta: 60000,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'buuz0',
      name: 'Бууз',
      subtitle: 'Гараар чимхсэн',
      price: 26000,
      image: 'fbuuz',
      description: 'Гараар чимхсэн баярын бууз. Чимхээд шууд хөлдөөдөг тул жигнэхэд шүүс нь гоождоггүй.',
      ingredients: 'Мах, гурил, сонгино, сармис, давс',
      category: 'ts',
      unit: 'pack',
      piecesPerKg: 28.889,
      sortOrder: 106,
      featured: false,
      optionGroups: [
        {
          title: 'Мах',
          type: 'single',
          options: [
            {
              name: 'Үхрийн',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хонины',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    },
    {
      code: 'bansh0',
      name: 'Банш',
      subtitle: 'Нимгэн гурилтай',
      price: 24000,
      image: 'fbansh',
      description: 'Жижиг, нимгэн гурилтай банш. Банштай цай, шөлөнд тохирно.',
      ingredients: 'Мах, гурил, сонгино, давс',
      category: 'ts',
      unit: 'pack',
      piecesPerKg: 80,
      sortOrder: 107,
      featured: false,
      optionGroups: [
        {
          title: 'Мах',
          type: 'single',
          options: [
            {
              name: 'Үхрийн',
              note: '',
              priceDelta: 0,
              isDefault: true
            },
            {
              name: 'Хонины',
              note: '',
              priceDelta: 0,
              isDefault: false
            }
          ]
        }
      ]
    }
  ]
};
