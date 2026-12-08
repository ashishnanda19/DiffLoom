"use client";

import { useState, type FormEvent } from "react";

const isEmail = (value: string) => /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value);

/** No backend: opens a pre-addressed message in the visitor's own mail app. */
export function DownloadForm({ contact }: { contact: string }) {
  const [email, setEmail] = useState("");
  const [status, setStatus] = useState<"idle" | "invalid" | "opened">("idle");

  function submit(event: FormEvent) {
    event.preventDefault();
    if (!isEmail(email.trim())) {
      setStatus("invalid");
      return;
    }
    const subject = encodeURIComponent("Tell me when Diffloom is ready");
    const body = encodeURIComponent(`Please email me when the first build is ready.\n\nMy address: ${email.trim()}`);
    window.location.href = `mailto:${contact}?subject=${subject}&body=${body}`;
    setStatus("opened");
  }

  return (
    <form onSubmit={submit} noValidate className="mt-8">
      <label htmlFor="email" className="block text-[14px] font-semibold">
        Your email
      </label>
      <div className="mt-2 flex flex-col gap-3 sm:flex-row">
        <input
          id="email"
          type="email"
          autoComplete="email"
          value={email}
          onChange={(event) => {
            setEmail(event.target.value);
            setStatus("idle");
          }}
          placeholder="you@example.com"
          aria-invalid={status === "invalid"}
          aria-describedby="email-help"
          className="min-h-12 w-full min-w-0 flex-1 rounded-full border border-[#8a90a3] bg-surface px-5 text-[16px] placeholder:text-muted aria-invalid:border-red-ink"
        />
        <button type="submit" className="btn btn-primary cursor-pointer">
          Tell me when it is ready
        </button>
      </div>
      <p id="email-help" aria-live="polite" className={`mt-3 text-[13.5px] leading-6 ${status === "invalid" ? "text-red-ink" : "text-muted"}`}>
        {status === "invalid" && "That does not look like an email address. Check it and try again."}
        {status === "opened" && `Your mail app should have opened. If nothing happened, write to ${contact}.`}
        {status === "idle" && "This opens a message in your mail app. The website stores nothing."}
      </p>
    </form>
  );
}
