import type { ReactNode } from 'react'

type JourneyPageProps = {
  id: string
  title: string
  intro: string
  profileHref: string
  children: ReactNode
}

export default function JourneyPage({ id, title, intro, profileHref, children }: JourneyPageProps) {
  return (
    <section className="section static-detail-section journey-page" id={id} aria-labelledby={`${id}-title`}>
      <div className="service-inner">
        <header className="section-heading wide service-header">
          <p className="eyebrow"><a className="service-text-link" href={profileHref}>Wenwu Xu</a></p>
          <h1 id={`${id}-title`}>{title}</h1>
          <p>{intro}</p>
        </header>
        <div className="service-panel journey-content">{children}</div>
      </div>
    </section>
  )
}
