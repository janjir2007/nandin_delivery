// backend-ийн JSON хэлбэрүүд (backend/src/models)
export type Page<T> = { items: T[]; total: number; page: number; limit: number; pages: number };

export type Admin = { id: number; name: string; email: string; role: "owner" | "staff"; active: boolean };

export type CategoryKey = "hot" | "frozen" | "raw" | "ts";
export type AnimalKey = "cow" | "sheep" | "chicken" | "pig";
export type Unit = "piece" | "kg" | "pack";

export type Option = { id: number; name: string; note: string; priceDelta: number; isDefault: boolean; sortOrder: number };
export type OptionGroup = { id: number; title: string; type: "single" | "multi"; sortOrder: number; options: Option[] };

export type Product = {
  id: number;
  code: string | null;
  name: string;
  subtitle: string;
  cut: string;
  unit: Unit;
  price: number;
  piecesPerKg: number | null;
  description: string;
  ingredients: string;
  image: string;
  active: boolean;
  inStock: boolean;
  featured: boolean;
  sortOrder: number;
  deletedAt: string | null;
  category: { id: number; key: CategoryKey; name: string };
  animal: { id: number; key: AnimalKey; name: string } | null;
  optionGroups: OptionGroup[];
};

export type OrderStatus = "new" | "preparing" | "ready" | "on_the_way" | "delivered" | "cancelled";

export type OrderItem = {
  id: number;
  productId: number;
  productName: string;
  unit: Unit;
  quantity: number;
  packs: Record<string, number>;
  pieces: number;
  options: { groupId: number; group: string; optionId: number; name: string; priceDelta: number }[];
  unitPrice: number;
  discountPct: number;
  total: number;
  weighedKg: number | null;
};

export type OrderEvent = {
  id: number;
  fromStatus: OrderStatus | null;
  toStatus: OrderStatus;
  actorType: "customer" | "staff" | "admin" | "system";
  actorName: string;
  note: string;
  createdAt: string;
};

export type Order = {
  id: number;
  number: number;
  status: OrderStatus;
  statusLabel: string;
  next: OrderStatus[];
  type: "normal" | "ts";
  addressLabel: string;
  addressText: string;
  addressNote: string;
  phone: string;
  customerName: string;
  note: string;
  deliveryDate: string | null;
  asap: boolean;
  timeSlot: string;
  paymentMethod: "qpay" | "card" | "cash";
  paymentStatus: "unpaid" | "paid" | "refunded";
  paidAmount: number;
  subtotal: number;
  discount: number;
  pointsUsed: number;
  deliveryFee: number;
  total: number;
  refundAmount: number;
  dueAmount: number;
  toCollect: number;
  cancelReason: string;
  rejectReason: string;
  cancelledBy: string;
  confirmedAt: string | null;
  deliveredAt: string | null;
  createdAt: string;
  courier: { id: number; code: string; name: string; phone: string } | null;
  items: OrderItem[];
  events?: OrderEvent[];
};

export type Staff = { id: number; code: string; name: string; phone: string; role: "store" | "courier"; active: boolean };

export type Settings = {
  isOpen: boolean;
  openNow: boolean;
  openHour: number;
  closeHour: number;
  hours: string;
  deliveryFee: number;
  soundOn: boolean;
  /** Цагаан сарын хүргэх өдрүүд (YYYY-MM-DD, хоёулаа орно). null бол урьдчилсан захиалга авахгүй. */
  tsFrom: string | null;
  tsTo: string | null;
};

export type Summary = {
  from: string;
  to: string;
  orders: number;
  delivered: number;
  cancelled: number;
  revenue: number;
  average: number;
  byStatus: Record<OrderStatus, number>;
  byDay: { date: string; count: number; revenue: number }[];
  topProducts: { productId: number; name: string; unit: Unit; quantity: number; revenue: number; orders: number }[];
};
