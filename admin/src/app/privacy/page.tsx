import type { Metadata } from "next";

const SITE = "https://king.nandinmeat.mn";
const SUPPORT_EMAIL = process.env.NEXT_PUBLIC_SUPPORT_EMAIL ?? "info@nandinmeat.mn";
const LAST_UPDATED = "2025-12-21";

export const metadata: Metadata = {
  title: "Нууцлалын бодлого",
  description:
    "NandinMeat King Tower захиалагчийн аппын нууцлалын бодлого. Утас, хүргэлтийн хаяг, захиалга, төлбөрийн мэдээллийг хэрхэн цуглуулж, ашигладаг талаар.",
  robots: { index: true, follow: true },
  alternates: { canonical: `${SITE}/privacy` },
};

function Section({ id, title, children }: { id: string; title: string; children: React.ReactNode }) {
  return (
    <section className="legal-sec" aria-labelledby={id}>
      <h2 id={id}>{title}</h2>
      {children}
    </section>
  );
}

export default function PrivacyPage() {
  return (
    <div className="fullscreen">
      <article className="legal-wrap legal-doc">
        <header className="legal-head">
          <p className="legal-brand">
            <b>NandinMeat</b>
            <span className="mute s">King Tower</span>
          </p>
          <h1>Нууцлалын бодлого</h1>
          <p className="mute s">
            Сүүлд шинэчилсэн: {LAST_UPDATED} ·{" "}
            <a href={`mailto:${SUPPORT_EMAIL}`}>{SUPPORT_EMAIL}</a>
          </p>
        </header>

        <p>
          Энэхүү бодлого нь <strong>NandinMeat King Tower</strong> захиалагчийн гар утасны апп (далайн <em>NandinMeat</em>)
          болон <a href={SITE}>{SITE}</a> хаягаар таны хувийн мэдээллийг хэрхэн цуглуулж, ашиглаж, хамгаалдаг талаар
          тайлбарлана. Аппыг ашигласнаар энэ бодлогыг зөвшөөрсөнд тооцно.
        </p>

        <Section id="operator" title="1. Оператор">
          <p>
            Үйлчилгээг үзүүлэгч: <strong>Нандин Мийт King Tower</strong> дэлгүүр (“Бид”, “Бидний”). Холбоо барих:{" "}
            <a href={`mailto:${SUPPORT_EMAIL}`}>{SUPPORT_EMAIL}</a>.
          </p>
        </Section>

        <Section id="collect" title="2. Ямар мэдээлэл цуглуулдаг вэ">
          <ul>
            <li>
              <strong>Утасны дугаар</strong> — нэвтрэх, SMS баталгаажуулах код илгээх, захиалгатай холбоотой мэдэгдэл
              илгээхэд.
            </li>
            <li>
              <strong>Профайл</strong> — таны оруулсан нэр (заавал биш).
            </li>
            <li>
              <strong>Хүргэлтийн хаяг</strong> — хороо, байр, орц, давхар, нэмэлт тэмдэглэл зэрэг таны оруулсан хаягийн
              мэдээлэл (GPS байршил цуглуулдаггүй).
            </li>
            <li>
              <strong>Захиалга</strong> — сагс, захиалгын түүх, сонгосон бүтээгдэхүүн, хүргэх цаг, төлбөрийн арга,
              урамшууллын код, оноо ашиглалт.
            </li>
            <li>
              <strong>Төлбөр</strong> — QPay, карт эсвэл бэлэн мөнгөөр төлөх сонголт. Картын дугаар болон CVV-ийг
              бидний сервер хадгалдаггүй; QPay-ээр төлөх үед төлбөрийг гуравдагч төлбөрийн үйлчилгээ үүрдэнэ.
            </li>
            <li>
              <strong>Техникийн мэдээлэл</strong> — аппын аюулгүй нэвтрэх токен (таны төхөөрөмж дээр хадгалагдана),
              серверт хандах хугацаа, алдааны бүртгэл (үйлчилгээг сайжруулахад).
            </li>
          </ul>
        </Section>

        <Section id="use" title="3. Мэдээллийг ямар зорилгоор ашигладаг вэ">
          <ul>
            <li>Бүртгэл үүсгэх, нэвтрэх, таныг таних</li>
            <li>Захиалаг хүлээн авах, бэлтгэх, хүргэх, төлөв мэдээлэх</li>
            <li>Төлбөр боловсруулах (QPay болон бусад сонгосон аргаар)</li>
            <li>Урамшууллын оноо, дуртай бүтээгдэхүүн хадгалах</li>
            <li>Хууль, журамд нийцэх, маргаан шийдвэрлэх, луйврыг сэргийлэх</li>
          </ul>
        </Section>

        <Section id="share" title="4. Гуравдагч этгээдтэй хуваалцах">
          <p>Бид таны мэдээллийг зарна, түрээслэнэ гэж борлуулдаггүй. Дараах тохиолдолд хуваалцна:</p>
          <ul>
            <li>
              <strong>Төлбөрийн үйлчилгээ (QPay)</strong> — онлайн төлбөр хийхэд шаардлагатай мэдээлэл
            </li>
            <li>
              <strong>SMS үйлчилгээ үзүүлэгч</strong> — баталгаажуулах код илгээхэд (зөвхөн утасны дугаар)
            </li>
            <li>
              <strong>Хостинг, аюулгүй байдлын үйлчилгээ</strong> — сервер ажиллуулах, нөөцлөлт
            </li>
            <li>
              <strong>Хуулийн шаардлага</strong> — шүүх, эрх бүхий байгууллагын хууль ёсны шаардлагаар
            </li>
          </ul>
        </Section>

        <Section id="security" title="5. Хадгалалт ба аюулгүй байдал">
          <p>
            Мэдээлэл Монгол Улсад эсвэл үйлчилгээ үзүүлэгч байршуулсан серверт хадгалагдана. HTTPS холболт, нууц үг
            хэшлэлт, хязгаарлагдсан хандах эрх зэрэг техник, зохион байгуулалтын арга хэмжээ авна. Ямар ч систем 100%
            аюулгүй байх боломжгүй тул абсолют баталгаа өгч чадахгүй.
          </p>
        </Section>

        <Section id="retention" title="6. Хадгалах хугацаа">
          <p>
            Бүртгэл, захиалгын түүхийг үйлчилгээ үзүүлэх, санхүү, эрх зүйн шаардлагыг биелүүлэх хугацаанд хадгална.
            SMS баталгаажуулах код түр хугацаанд (хэдхэн минут) хадгалагдана. Та холбоо барьж мэдээлэл арилгах
            хүсэлт гаргаж болно — хуульд заасан хадгалах үүрэг үлдсэн тохиолдолд бүрэн устгахгүй байж болно.
          </p>
        </Section>

        <Section id="rights" title="7. Таны эрх">
          <ul>
            <li>Профайл, хаягаа апп дотор засах, хаяг устгах</li>
            <li>
              Хувийн мэдээллийн хуулалт, засвар, устгах хүсэлт —{" "}
              <a href={`mailto:${SUPPORT_EMAIL}`}>{SUPPORT_EMAIL}</a>
            </li>
            <li>Захиалгыг “Шинэ” төлөвт байхад цуцлах (аппын боломжоор)</li>
          </ul>
        </Section>

        <Section id="children" title="8. Хүүхэд">
          <p>
            Апп нь 18-аас доош насны хүүхдэд зориулагдаагүй. Хүүхдийн мэдээлэл санамсаргүй цуглуулсан гэж үзвэл бидэнтэй
            холбогдоно уу — холбогдох мэдээллийг устгана.
          </p>
        </Section>

        <Section id="changes" title="9. Бодлогын өөрчлөлт">
          <p>
            Бодлогыг шинэчилж болно. Шинэчилсэн хувилбарыг энэ хуудсанд “Сүүлд шинэчилсэн” огноотой нийтэлнэ. Чухал
            өөрчлөлтийн дараа апп эсвэл өөр аргаар мэдэгдэж болно.
          </p>
        </Section>

        <hr className="legal-rule" />

        <section className="legal-sec" aria-labelledby="privacy-en">
          <h2 id="privacy-en">Privacy Policy (English)</h2>
          <p className="mute s">Summary for app store review; the Mongolian text above is authoritative where they differ.</p>
          <p>
            <strong>NandinMeat</strong> (King Tower store) operates the NandinMeat mobile ordering app. We collect phone
            number (SMS login), optional name, delivery addresses you enter, order and payment-related data, favorites,
            and loyalty points. We do not collect precise GPS location. Card details are processed by our payment partner
            (QPay); we do not store full card numbers on our servers. Data is used to provide delivery, process payments,
            send order updates, and comply with law. We share data only with payment/SMS/hosting providers as needed, not
            for selling your data. Contact: <a href={`mailto:${SUPPORT_EMAIL}`}>{SUPPORT_EMAIL}</a>. Last updated:{" "}
            {LAST_UPDATED}.
          </p>
        </section>
      </article>
    </div>
  );
}