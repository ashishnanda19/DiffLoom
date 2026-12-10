import Link from "next/link";

export default function NotFound() {
  return (
    <div className="shell hero-in py-[120px] text-center">
      <h1 className="display text-[clamp(36px,6vw,64px)]">
        No page here. <span className="serif-line">Nothing was changed.</span>
      </h1>
      <p className="mt-5 text-muted">The address may be old or mistyped.</p>
      <Link href="/" className="btn btn-secondary mt-8">
        Back to the start
      </Link>
    </div>
  );
}
