import Link from "next/link";

export default function NotFound() {
  return (
    <div className="fullscreen">
      <div className="lgn">
        <h1>Хуудас олдсонгүй</h1>
        <Link className="btn" href="/orders">
          Захиалга руу буцах
        </Link>
      </div>
    </div>
  );
}
