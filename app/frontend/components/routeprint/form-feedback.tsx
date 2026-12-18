import { CircleAlert } from "lucide-react"

import { Alert, AlertTitle } from "@/components/ui/alert"
import { FieldError } from "@/components/ui/field"

export function FormError({ message }: { message?: string | null }) {
  if (!message) return null

  return (
    <Alert
      variant="destructive"
      className="border-destructive/40 bg-destructive/5"
    >
      <CircleAlert aria-hidden="true" />
      <AlertTitle className="wrap-anywhere">{message}</AlertTitle>
    </Alert>
  )
}

export function InlineError({ id, message }: { id: string; message?: string }) {
  if (!message) return null

  return (
    <FieldError id={id} className="flex items-start gap-1.5 font-medium">
      <CircleAlert aria-hidden="true" className="mt-0.5 size-4 shrink-0" />
      <span className="wrap-anywhere">{message}</span>
    </FieldError>
  )
}
