import { Download } from 'lucide-react'
import type { Language } from './i18n'

export const professionalServiceRoute = '/people/professional-service/'

const serviceCopy = {
  en: {
    name: 'Wenwu Xu',
    title: 'Professional Service',
    intro: 'My work with scientific journals and The Minerals, Metals & Materials Society (TMS), from reviewing manuscripts to organizing symposia and serving on committees.',
    sectionNav: 'On this page',
    editorial: 'Editorial & Peer Review',
    appointments: 'Editorial appointments',
    appointmentRecords: [
      ['Nov 2026', 'Editorial Board Member · Advanced Materials and Intelligent Manufacturing', 'Accepted the appointment. The start date is pending.'],
      ['Since Sep 2026', 'Editorial Board Member and Academic Editor · Materials', 'Handle manuscripts and support the Materials Simulation and Design section.'],
      ['Since 2025', 'JOM Advisor · TMS', 'Represent the Process Technology and Modeling Committee in JOM editorial programming and develop technical topics.'],
      ['Since Apr 2023', 'Associate Editor · Frontiers in Materials', 'Handle manuscripts and coordinate peer review for the Computational Materials Science section.'],
    ],
    collections: 'Selected guest editorships',
    collectionRecords: [
      ['Jul 2026', 'Emerging Field-Assisted Processing for Advanced Materials', 'Lead Guest Editor for the JOM topic, which published 24 papers.'],
      ['2026', 'Artificial Intelligence Applications in ICME', 'Lead Guest Editor for the Integrating Materials and Manufacturing Innovation topical collection developed alongside the TMS symposium.'],
      ['2023–2024', 'Modeling and Experimentation of Imperfections in Materials', 'Lead Topic Editor for the Frontiers in Materials collection on defect modeling and characterization.'],
      ['2021–2023', 'Nanocrystalline Bulk Materials at Multiple Scales', 'Lead Guest Editor for the Crystals special issue.'],
    ],
    review: 'Journal peer review',
    reviewText: 'Since 2017, I have served as an invited reviewer for more than 25 journals, including Acta Materialia, Computational Materials Science, Journal of the American Chemical Society, and Ceramics International.',
    recognition: 'Editorial recognition',
    recognitionText: 'In 2026, I received Springer Nature’s Editorial Contribution and Author Service awards for my work with JOM.',
    editorialCv: 'Download Full Editorial CV (PDF)',
    tms: 'TMS Service & Leadership',
    milestones: 'TMS milestones',
    tmsRecords: [
      ['2015', 'First TMS talk · Orlando', 'While working with Peter Lee as a postdoctoral researcher at the University of Manchester, I presented our synchrotron X-ray study of ultrasound-driven bubble formation in molten aluminum–copper.'],
      ['2018', 'First TMS meeting as SDSU faculty', 'Gave an invited talk on metal–oxide interface stability at the annual meeting in Phoenix.'],
      ['2023', 'Symposium co-organizer and session chair', 'Co-organized the powder materials symposium and chaired a session in San Diego.'],
      ['2025', 'Founded the AI-ICME symposium', 'Led the first Artificial Intelligence Applications in Integrated Computational Materials Engineering symposium and served on the organizing committee for the 8th World Congress on ICME.'],
      ['2026', 'Led two symposia in San Diego', 'Led AI-ICME and Chemistry and Physics of Interfaces, co-organized the symposium honoring Eugene Olevsky, and chaired six sessions.'],
      ['Mar 2027', 'Organizing four TMS 2027 symposia', 'Lead organizer for AI-ICME and Field-Assisted Material Processing and Solidification, co-organizer for two other symposia, and editor of the field-assisted processing proceedings.'],
      ['2027–2030', 'TMS Program Committee and division council', 'Appointed as the Materials Processing & Manufacturing Division representative, with a vote on both bodies. My term begins after the March 2027 annual meeting.'],
    ],
    research: 'Presentations and proceedings',
    presentationCount: 'The record covers 26 presentations through 2026 and 11 accepted for TMS 2027, including presentations by students and collaborators. It also lists four published proceedings papers and one accepted for 2027.',
    video: 'My TMS record on video',
    videoInfo: '4 min 18 sec · English captions',
    videoFallback: 'Open the TMS video (MP4)',
    tmsCv: 'Download Full TMS Record (PDF)',
    announcement: 'Read the TMS appointment announcement',
  },
  'zh-TW': {
    name: 'Wenwu Xu',
    title: '專業服務',
    intro: '我在科學期刊與美國礦物、金屬與材料學會（TMS）的服務，包括審查論文、籌辦專題研討會及參與委員會工作。',
    sectionNav: '本頁內容',
    editorial: '期刊編輯與同儕審查',
    appointments: '期刊編輯職務',
    appointmentRecords: [
      ['2026 年 11 月', '《Advanced Materials and Intelligent Manufacturing》編輯委員', '已接受聘任，任期起始日期待確認。'],
      ['2026 年 9 月起', '《Materials》編輯委員及學術編輯', '負責材料模擬與設計專欄的稿件處理，並協助推動專欄發展。'],
      ['2025 年起', 'TMS《JOM》顧問', '代表製程技術與建模委員會參與《JOM》的編輯規劃與技術專題籌備。'],
      ['2023 年 4 月起', '《Frontiers in Materials》副編輯', '負責計算材料科學專欄的稿件處理與同儕審查。'],
    ],
    collections: '客座編輯專題選錄',
    collectionRecords: [
      ['2026 年 7 月', '先進材料的新興場輔助加工', '擔任《JOM》專題主編，專題共發表 24 篇論文。'],
      ['2026', '整合計算材料工程的人工智慧應用', '配合 TMS 專題研討會籌劃《Integrating Materials and Manufacturing Innovation》專題，並擔任主編。'],
      ['2023–2024', '材料缺陷的建模與實驗', '擔任《Frontiers in Materials》材料缺陷建模與表徵專題的主編。'],
      ['2021–2023', '塊體奈米晶材料的多尺度研究', '擔任《Crystals》專刊主編。'],
    ],
    review: '期刊同儕審查',
    reviewText: '自 2017 年起，我受邀為逾 25 種期刊審稿，包括《Acta Materialia》、《Computational Materials Science》、《Journal of the American Chemical Society》與《Ceramics International》。',
    recognition: '編輯獎項',
    recognitionText: '2026 年，我因《JOM》的編輯工作獲頒 Springer Nature 的編輯貢獻獎與作者服務獎。',
    editorialCv: '下載完整編輯經歷（英文 PDF）',
    tms: 'TMS 學會服務與領導',
    milestones: 'TMS 里程碑',
    tmsRecords: [
      ['2015', '首場 TMS 演講 · 奧蘭多', '在英國曼徹斯特大學與 Peter Lee 合作從事博士後研究期間，我在 TMS 報告了以同步輻射 X 光觀察超音波作用下熔融鋁銅合金中氣泡形成的研究。'],
      ['2018', '首次以 SDSU 教師身分參加 TMS', '在鳳凰城年會受邀報告金屬與氧化物的界面穩定性。'],
      ['2023', '共同籌辦專題研討會並主持分場', '在聖地牙哥共同籌辦粉末材料專題研討會，並主持分場。'],
      ['2025', '創辦 AI-ICME 專題研討會', '主辦首屆整合計算材料工程人工智慧應用專題研討會，並參與第八屆 ICME 世界大會的籌備委員會。'],
      ['2026', '在聖地牙哥主辦兩場專題研討會', '主辦 AI-ICME 與界面化學及物理專題，共同籌辦向 Eugene Olevsky 致敬的研討會，並主持六個分場。'],
      ['2027 年 3 月', '籌辦 TMS 2027 的四場專題研討會', '主辦 AI-ICME 與場輔助材料加工及凝固專題，共同籌辦另兩場專題研討會，並擔任場輔助加工專題論文集編輯。'],
      ['2027–2030', 'TMS 議程委員會與分會理事會', '獲任命代表材料加工與製造分會，並在兩個委員會均有投票權。任期自 2027 年 3 月年會結束後開始。'],
    ],
    research: '會議發表與論文集',
    presentationCount: '截至 2026 年共有 26 項會議發表，另有 11 項獲 TMS 2027 接受，其中包括學生與合作者的報告。另有四篇已出版的會議論文及一篇已獲 2027 年論文集接受的論文。',
    video: '我的 TMS 經歷影片',
    videoInfo: '4 分 18 秒 · 英文字幕',
    videoFallback: '開啟 TMS 影片（MP4）',
    tmsCv: '下載完整 TMS 經歷（英文 PDF）',
    announcement: '閱讀 TMS 任命消息',
  },
}

function ServiceMilestones({ heading, records }: { heading: string; records: string[][] }) {
  return (
    <div className="service-milestones">
      <h3>{heading}</h3>
      <ul role="list">
        {records.map(([date, title, detail]) => (
          <li key={title}>
            <span className="service-milestone-date">{date}</span>
            <div><strong>{title}</strong><p>{detail}</p></div>
          </li>
        ))}
      </ul>
    </div>
  )
}

export default function ProfessionalService({ language, appointmentUrl }: { language: Language; appointmentUrl: string }) {
  const copy = serviceCopy[language]
  const media = `${import.meta.env.BASE_URL}media/professional-service/`
  const video = `${media}wenwu-xu-tms-record.mp4`

  return (
    <section className="section static-detail-section professional-service" id="professional-service" aria-labelledby="service-title">
      <div className="service-inner">
        <header className="section-heading wide service-header">
          <p className="eyebrow">{copy.name}</p>
          <h1 id="service-title">{copy.title}</h1>
          <p>{copy.intro}</p>
        </header>
        <nav className="service-nav" aria-label={copy.sectionNav}>
          <a href="#editorial-peer-review">{copy.editorial}</a>
          <a href="#tms-service-leadership">{copy.tms}</a>
        </nav>
        <section className="service-panel" id="editorial-peer-review" aria-labelledby="editorial-title">
          <h2 id="editorial-title">{copy.editorial}</h2>
          <div className="service-editorial-grid">
            <ServiceMilestones heading={copy.appointments} records={copy.appointmentRecords} />
            <ServiceMilestones heading={copy.collections} records={copy.collectionRecords} />
          </div>
          <div className="service-editorial-grid service-record-notes">
            <div>
              <h3>{copy.review}</h3>
              <p>{copy.reviewText}</p>
            </div>
            <div>
              <h3>{copy.recognition}</h3>
              <p>{copy.recognitionText}</p>
            </div>
          </div>
          <a className="button service-download" href={`${media}wenwu-xu-editorial-experience-cv.pdf`} download>
            <Download size={18} aria-hidden="true" />{copy.editorialCv}
          </a>
        </section>
        <section className="service-panel" id="tms-service-leadership" aria-labelledby="tms-service-title">
          <h2 id="tms-service-title">{copy.tms}</h2>
          <div className="service-tms-grid">
            <div>
              <ServiceMilestones heading={copy.milestones} records={copy.tmsRecords} />
              <a className="service-text-link" href={appointmentUrl}>{copy.announcement}</a>
            </div>
            <div>
              <h3>{copy.research}</h3>
              <p>{copy.presentationCount}</p>
              <h3 id="tms-video-title">{copy.video}</h3>
              <p className="service-video-info">{copy.videoInfo}</p>
              <video controls playsInline preload="none" width="1920" height="1080"
                poster={`${media}wenwu-xu-tms-record-poster.webp`} aria-labelledby="tms-video-title">
                <source src={video} type="video/mp4" />
                <track kind="captions" src={`${media}wenwu-xu-tms-record.en.vtt`} srcLang="en" label="English" />
                <a href={video}>{copy.videoFallback}</a>
              </video>
            </div>
          </div>
          <a className="button service-download" href={`${media}wenwu-xu-tms-record-cv.pdf`} download>
            <Download size={18} aria-hidden="true" />{copy.tmsCv}
          </a>
        </section>
      </div>
    </section>
  )
}
