import { useEffect, useState } from "react"
import { CheckCircle2, Minus, PlaneTakeoff, Plus } from "lucide-react"
import { Button } from "@/components/ui/button"
import { Card, CardContent } from "@/components/ui/card"
import FlightForm from "../Flights/flight-form"
import type { FlightFormProps } from "../Flights/types"

type Props = { form: FlightFormProps; warnings?: string[] }

export default function FlightEntryPanel({ form, warnings }: Props) {
  const [expanded, setExpanded] = useState(true)
  const [notice, setNotice] = useState(Boolean(warnings))
  useEffect(() => {
    if (!warnings || warnings.length) return
    const timeout = window.setTimeout(() => setNotice(false), 3500)
    return () => window.clearTimeout(timeout)
  }, [warnings])
  return (
    <Card className="max-h-[min(65dvh,calc(100dvh-7rem))] md:max-h-[calc(100dvh-7rem)] gap-0 bg-background py-0 text-foreground shadow-lg">
      <Button
        variant="ghost"
        type="button"
        className="h-12 w-full justify-start gap-2 px-4 text-base font-semibold hover:bg-muted"
        aria-expanded={expanded}
        aria-controls="flight-entry"
        onClick={() => setExpanded(!expanded)}
      >
        <PlaneTakeoff className="size-5 text-primary" aria-hidden="true" />
        {form.copy.new_title}
        {expanded ? (
          <Minus className="ml-auto" aria-hidden="true" />
        ) : (
          <Plus className="ml-auto" aria-hidden="true" />
        )}
      </Button>
      <CardContent
        id="flight-entry"
        hidden={!expanded}
        className="min-h-0 scroll-pb-16 overflow-y-auto overscroll-contain px-4 pt-2 pb-2"
      >
        {notice && warnings && (
          <div
            role="status"
            className="mb-3 rounded-lg bg-muted p-2 text-sm text-primary"
          >
            <span className="flex items-center gap-2 font-medium">
              <CheckCircle2 className="size-4" />
              {form.copy.added}
            </span>
            {warnings.map((text) => (
              <p key={text}>{text}</p>
            ))}
          </div>
        )}
        <FlightForm {...form} />
      </CardContent>
    </Card>
  )
}
