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
    editorialIntro: 'I handle manuscripts and develop journal collections in computational materials science, materials processing, and manufacturing.',
    appointments: 'Editorial appointments',
    appointmentsText: 'Associate Editor for Frontiers in Materials, Editorial Board Member and Academic Editor for Materials, and JOM Advisor for the TMS Process Technology & Modeling Committee.',
    collections: 'Guest editing & peer review',
    collectionsText: 'I led the July 2026 JOM topic on field-assisted processing and have served as an invited reviewer for more than 25 journals, including Acta Materialia and Computational Materials Science.',
    editorialCv: 'Download Editorial Experience CV (PDF)',
    tms: 'TMS Service & Leadership',
    tmsIntro: 'I gave my first TMS talk in Orlando in 2015 while working with Peter Lee as a postdoctoral researcher at the University of Manchester. I presented our synchrotron X-ray study of how bubbles form in molten aluminum–copper under ultrasound.',
    milestones: 'Selected milestones',
    timeline: [
      ['2015', 'Joined TMS and also spoke at the TMS World Congress on ICME in Colorado Springs.'],
      ['2023', 'Co-organized a powder materials symposium and chaired a session in San Diego.'],
      ['2025', 'Founded and led the Artificial Intelligence Applications in Integrated Computational Materials Engineering (AI-ICME) symposium.'],
      ['2027–2030', 'Appointed to represent the Materials Processing & Manufacturing Division on the TMS Program Committee and to serve on the division council. My term begins after the March 2027 annual meeting.'],
    ],
    video: 'My TMS record on video',
    videoInfo: '4 min 18 sec · English captions',
    videoFallback: 'Open the TMS video (MP4)',
    presentationCount: 'The record covers 26 presentations through 2026 and 11 accepted for TMS 2027, including presentations by students and collaborators.',
    tmsCv: 'Download TMS Record CV (PDF)',
    announcement: 'Read the TMS appointment announcement',
  },
  'zh-TW': {
    name: 'Wenwu Xu',
    title: '專業服務',
    intro: '我在科學期刊與美國礦物、金屬與材料學會（TMS）的服務，包括審查論文、籌辦專題研討會及參與委員會工作。',
    sectionNav: '本頁內容',
    editorial: '期刊編輯與同儕審查',
    editorialIntro: '我的期刊工作包括處理投稿與籌劃專刊，範圍涵蓋計算材料科學、材料加工及製造。',
    appointments: '期刊編輯職務',
    appointmentsText: '擔任《Frontiers in Materials》副編輯、《Materials》編輯委員及學術編輯，並代表 TMS 製程技術與建模委員會擔任《JOM》顧問。',
    collections: '客座編輯與同儕審查',
    collectionsText: '我主編《JOM》2026 年 7 月的場輔助材料加工專題，也曾應邀為逾 25 種期刊審稿，包括《Acta Materialia》與《Computational Materials Science》。',
    editorialCv: '下載期刊編輯經歷履歷（英文 PDF）',
    tms: 'TMS 學會服務與領導',
    tmsIntro: '2015 年，我在英國曼徹斯特大學與 Peter Lee 合作從事博士後研究，並在奧蘭多發表我的第一場 TMS 演講。我報告了我們如何利用同步輻射 X 光觀察超音波作用下熔融鋁銅合金中的氣泡形成。',
    milestones: '重要里程碑',
    timeline: [
      ['2015', '加入 TMS，並於同年在科羅拉多泉舉辦的 TMS 整合計算材料工程世界大會發表演講。'],
      ['2023', '在聖地牙哥共同籌辦粉末材料專題研討會，並主持分場。'],
      ['2025', '創辦並主辦整合計算材料工程人工智慧應用（AI-ICME）專題研討會。'],
      ['2027–2030', '獲任命為材料加工與製造分會在 TMS 議程委員會的代表，並擔任分會理事。任期自 2027 年 3 月年會結束後開始。'],
    ],
    video: '我的 TMS 經歷影片',
    videoInfo: '4 分 18 秒 · 英文字幕',
    videoFallback: '開啟 TMS 影片（MP4）',
    presentationCount: '紀錄涵蓋截至 2026 年的 26 項發表，以及獲 TMS 2027 接受的 11 項發表，包括學生與合作者的報告。',
    tmsCv: '下載 TMS 經歷履歷（英文 PDF）',
    announcement: '閱讀 TMS 任命消息',
  },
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
          <p>{copy.editorialIntro}</p>
          <div className="service-editorial-grid">
            <div>
              <h3>{copy.appointments}</h3>
              <p>{copy.appointmentsText}</p>
            </div>
            <div>
              <h3>{copy.collections}</h3>
              <p>{copy.collectionsText}</p>
            </div>
          </div>
          <a className="button primary service-download" href={`${media}wenwu-xu-editorial-experience-cv.pdf`} download>
            <Download size={18} aria-hidden="true" />{copy.editorialCv}
          </a>
        </section>
        <section className="service-panel" id="tms-service-leadership" aria-labelledby="tms-service-title">
          <h2 id="tms-service-title">{copy.tms}</h2>
          <p className="service-tms-intro">{copy.tmsIntro}</p>
          <div className="service-tms-grid">
            <div>
              <h3 id="tms-video-title">{copy.video}</h3>
              <p className="service-video-info">{copy.videoInfo}</p>
              <video controls playsInline preload="none" width="1920" height="1080"
                poster={`${media}wenwu-xu-tms-record-poster.webp`} aria-labelledby="tms-video-title">
                <source src={video} type="video/mp4" />
                <track kind="captions" src={`${media}wenwu-xu-tms-record.en.vtt`} srcLang="en" label="English" />
                <a href={video}>{copy.videoFallback}</a>
              </video>
              <p>{copy.presentationCount}</p>
              <a className="button primary service-download" href={`${media}wenwu-xu-tms-record-cv.pdf`} download>
                <Download size={18} aria-hidden="true" />{copy.tmsCv}
              </a>
            </div>
            <div className="service-milestones">
              <h3>{copy.milestones}</h3>
              <ol>
                {copy.timeline.map(([year, milestone]) => (
                  <li key={year}><strong>{year}</strong><span>{milestone}</span></li>
                ))}
              </ol>
              <a className="service-text-link" href={appointmentUrl}>{copy.announcement}</a>
            </div>
          </div>
        </section>
      </div>
    </section>
  )
}
