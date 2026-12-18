import { Link, useForm } from "@inertiajs/react"
import { useEffect, useRef, useState, type FormEvent } from "react"
import { toast } from "sonner"
import AirlinePicker from "@/components/routeprint/airline-picker"
import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert"
import { Button } from "@/components/ui/button"
import {
  Field,
  FieldError,
  FieldGroup,
  FieldLabel,
} from "@/components/ui/field"
import { Input } from "@/components/ui/input"
import AirportPicker from "./airport-picker"
import type { FlightFormProps, FlightValues } from "./types"

export default function FlightForm(props: FlightFormProps) {
  const {
    copy,
    values,
    selected,
    urls,
    editing,
    duplicates,
    formErrors,
    airlinePicker,
  } = props
  const form = useForm({ flight: { ...values, confirmed_duplicate: false } })
  const [choices, setChoices] = useState(selected)
  const [adding, setAdding] = useState({ marketing: false, operating: false })
  const busy = form.processing || adding.marketing || adding.operating
  const data = form.data.flight
  const sameRoute = (
    ["departure_place_id", "arrival_place_id", "departure_date"] as const
  ).every((key) => data[key] === values[key])
  const hasDuplicates = duplicates.length > 0 && sameRoute
  const feedback = useRef<HTMLFormElement>(null)
  useEffect(() => {
    if (hasDuplicates || Object.keys(formErrors).length) {
      feedback.current
        ?.querySelector('[role="alert"]')
        ?.scrollIntoView({ block: "nearest" })
    }
  }, [hasDuplicates, formErrors])

  function change(key: keyof FlightValues, value: string) {
    form.setData("flight", {
      ...data,
      [key]: value,
      confirmed_duplicate: false,
    })
  }
  function save(confirmed: boolean) {
    if (busy) return
    form.transform((current) => ({
      flight: { ...current.flight, confirmed_duplicate: confirmed },
    }))
    if (editing) form.patch(urls.submit)
    else
      form.post(urls.submit, {
        preserveState: true,
        preserveUrl: true,
        preserveScroll: true,
        replace: true,
        onSuccess: ({ props }) => {
          if (props.savedFlight) toast.success(copy.added, { duration: 3500 })
        },
      })
  }
  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    if (!hasDuplicates && event.target === event.currentTarget) save(false)
  }
  function error(key: keyof FlightValues | "base") {
    if (key !== "base" && data[key] !== values[key]) return
    return (
      formErrors[key] ||
      form.errors[`flight.${key}` as keyof typeof form.errors]
    )
  }
  function scheduleField(
    key:
      | "departure_date"
      | "arrival_date"
      | "departure_time"
      | "arrival_time"
      | "flight_number",
  ) {
    return (
      <Field key={key} data-invalid={Boolean(error(key)) || undefined}>
        <FieldLabel htmlFor={key}>{copy.fields[key]}</FieldLabel>
        <Input
          className="h-10 min-w-0 bg-background md:h-9"
          id={key}
          type={
            key.includes("date")
              ? "date"
              : key.includes("time")
                ? "time"
                : "text"
          }
          required={key === "departure_date"}
          maxLength={key === "flight_number" ? 16 : undefined}
          aria-invalid={Boolean(error(key))}
          aria-describedby={error(key) ? key + "-error" : undefined}
          value={data[key]}
          onChange={(event) => change(key, event.target.value)}
        />
        <FieldError id={key + "-error"}>{error(key)}</FieldError>
      </Field>
    )
  }
  function carrierField(role: "marketing" | "operating") {
    const key = `${role}_airline_id` as const
    return (
      <Field data-invalid={Boolean(error(key)) || undefined}>
        <FieldLabel htmlFor={key}>{copy.fields[key]}</FieldLabel>
        <AirlinePicker
          onAdding={(next) => setAdding((prev) => ({ ...prev, [role]: next }))}
          triggerId={key}
          clear={copy.clear}
          invalid={Boolean(error(key))}
          copy={airlinePicker.copy}
          countries={airlinePicker.countries}
          flightDate={data.departure_date}
          searchUrl={urls.airlineSearch}
          submitUrl={urls.airlineSubmit}
          value={choices[role]}
          onChange={(airline) => {
            setChoices((current) => ({ ...current, [role]: airline }))
            change(key, airline?.id ?? "")
          }}
        />
        <FieldError id={key + "-error"}>{error(key)}</FieldError>
      </Field>
    )
  }

  return (
    <form
      ref={feedback}
      onSubmit={submit}
      aria-label={editing ? copy.edit_title : copy.new_title}
      className="text-sm"
    >
      <fieldset
        disabled={form.processing}
        className="flex min-w-0 flex-col gap-3 [&_[data-slot=field]]:min-w-0 [&_[data-slot=field]]:gap-1 [&_input]:border-border [&_input:focus-visible]:border-primary [&_input:focus-visible]:ring-primary/20 [&_[role=alert]]:font-medium [&_[data-slot=field-error]]:border-l-2 [&_[data-slot=field-error]]:border-current [&_[data-slot=field-error]]:pl-2 [&_[data-slot=field-error]]:text-red-800"
      >
        <FieldGroup className="grid gap-3">
          {(["departure", "arrival"] as const).map((role) => {
            const key = `${role}_place_id` as const
            return (
              <Field key={role} data-invalid={Boolean(error(key)) || undefined}>
                <FieldLabel htmlFor={key}>{copy.fields[key]}</FieldLabel>
                <AirportPicker
                  id={key}
                  value={choices[role]}
                  copy={copy}
                  searchUrl={urls.airportSearch}
                  invalid={Boolean(error(key))}
                  onChange={(airport) => {
                    setChoices((current) => ({
                      ...current,
                      [role]: airport,
                    }))
                    change(key, airport?.id ?? "")
                  }}
                />
                <FieldError id={key + "-error"}>{error(key)}</FieldError>
              </Field>
            )
          })}
        </FieldGroup>
        <FieldGroup className="grid grid-cols-[minmax(0,1.25fr)_minmax(0,1fr)] items-start gap-3">
          {scheduleField("departure_date")}
          {scheduleField("departure_time")}
        </FieldGroup>
        <FieldGroup
          className={
            adding.marketing
              ? "grid gap-3"
              : "grid grid-cols-[minmax(0,1.7fr)_minmax(0,1fr)] items-start gap-3 has-[[aria-expanded=true]]:grid-cols-1"
          }
        >
          {carrierField("marketing")}
          {scheduleField("flight_number")}
        </FieldGroup>
        <details
          open={Boolean(
            error("arrival_date") ||
            error("arrival_time") ||
            error("operating_airline_id") ||
            values.arrival_date ||
            values.arrival_time ||
            values.operating_airline_id,
          )}
        >
          <summary className="cursor-pointer rounded-md py-1 font-medium text-primary focus-visible:outline-2">
            {copy.additional}
          </summary>
          <FieldGroup className="grid grid-cols-[minmax(0,1.25fr)_minmax(0,1fr)] gap-3 pt-2">
            {scheduleField("arrival_date")}
            {scheduleField("arrival_time")}
          </FieldGroup>
          <p className="pt-2 text-xs text-muted-foreground">
            {copy.local_time}
          </p>
          <FieldGroup className="pt-3">{carrierField("operating")}</FieldGroup>
        </details>
        {error("base") ? <FieldError>{error("base")}</FieldError> : null}
        {hasDuplicates ? (
          <Alert>
            <AlertTitle>{copy.duplicate}</AlertTitle>
            <AlertDescription>
              <ul>
                {duplicates.map((flight) => (
                  <li key={flight.id}>
                    <Link href={flight.urls.show}>
                      {flight.departureDate} · {flight.departureAirport.name} →{" "}
                      {flight.arrivalAirport.name}
                    </Link>
                  </li>
                ))}
              </ul>
              <Button
                type="button"
                className="mt-3 h-auto min-h-10 max-w-full whitespace-normal"
                disabled={busy}
                onClick={(event) => {
                  if (event.currentTarget.form?.reportValidity()) save(true)
                }}
              >
                {copy.confirm_duplicate}
              </Button>
            </AlertDescription>
          </Alert>
        ) : null}
        <div
          className={
            editing
              ? "flex flex-wrap gap-3"
              : "sticky bottom-0 -mt-2 flex bg-background py-2 empty:hidden"
          }
        >
          {!hasDuplicates ? (
            <Button type="submit" className="h-10 flex-1" disabled={busy}>
              {form.processing
                ? copy.saving
                : editing
                  ? copy.save
                  : copy.submit_new}
            </Button>
          ) : null}
          {editing && (
            <Button asChild variant="outline" className="h-10">
              <Link href={urls.index}>{copy.cancel}</Link>
            </Button>
          )}
        </div>
      </fieldset>
    </form>
  )
}
