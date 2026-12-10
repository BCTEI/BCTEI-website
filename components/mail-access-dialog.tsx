"use client"

import { Mail } from "lucide-react"
import { Button } from "@/components/ui/button"
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
  DialogTrigger,
} from "@/components/ui/dialog"

// Mailboxes are hosted by Libyan Spider (cPanel), not Microsoft 365.
// "ms-outlook:" launches the Outlook desktop app already set up on staff PCs.
const OUTLOOK_URL = "ms-outlook:"
const WEBMAIL_URL = "https://webmail.bctei.ly"

export function MailAccessDialog() {
  return (
    <Dialog>
      <DialogTrigger asChild>
        <button
          type="button"
          className="p-2 text-foreground hover:text-primary transition-colors"
          aria-label="البريد الإلكتروني للمركز"
          title="البريد الإلكتروني للمركز"
        >
          <Mail size={24} />
        </button>
      </DialogTrigger>
      <DialogContent dir="rtl" className="sm:max-w-sm">
        <DialogHeader className="text-right sm:text-right">
          <DialogTitle>البريد الإلكتروني للمركز</DialogTitle>
          <DialogDescription>اختر طريقة فتح بريدك</DialogDescription>
        </DialogHeader>
        <div className="flex flex-col gap-3">
          <div className="flex flex-col gap-1">
            <Button asChild>
              <a href={OUTLOOK_URL}>فتح Outlook</a>
            </Button>
            <p className="text-xs text-muted-foreground text-center">
              يتطلب تثبيت Outlook على الجهاز
            </p>
          </div>
          <Button asChild variant="outline">
            <a href={WEBMAIL_URL} target="_blank" rel="noopener noreferrer">
              فتح البريد عبر المتصفح
            </a>
          </Button>
        </div>
      </DialogContent>
    </Dialog>
  )
}
