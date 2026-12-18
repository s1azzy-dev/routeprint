import { useId, useState } from "react"
import { FormError, InlineError } from "./form-feedback"
import { ReferenceInput } from "./reference-input"
import { Badge } from "@/components/ui/badge"
import { Button } from "@/components/ui/button"
import { Checkbox } from "@/components/ui/checkbox"
import {
  Field,
  FieldContent,
  FieldDescription,
  FieldGroup,
  FieldLabel,
} from "@/components/ui/field"
import { Input } from "@/components/ui/input"
import {
  Select,
  SelectContent,
  SelectGroup,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from "@/components/ui/select"
import { Spinner } from "@/components/ui/spinner"

export type AirlineChoice = {
  countryName: string | null
  id: string
  inactive: boolean
  name: string
  pending: boolean
  preferredCode: string | null
}

export type AirlinePickerCopy = {
  addAction: string
  addDescription: string
  addTitle: string
  cancel: string
  confirmation: string
  createAction: string
  creating: string
  fields: {
    code: { description: string; label: string }
    country: { label: string; none: string }
    name: { label: string }
  }
  inactive: string
  noResults: string
  pending: string
  searchError: string
  select: string
  searchLabel: string
  searching: string
  submitError: string
  validation: {
    code: string
    confirmation: string
    country: string
    name: string
  }
}

type CountryOption = { id: string; name: string }

type AirlinePickerProps = {
  triggerId?: string
  clear: string
  invalid?: boolean
  onAdding?: (adding: boolean) => void
  copy: AirlinePickerCopy
  countries: CountryOption[]
  flightDate?: string
  onChange: (airline: AirlineChoice | null) => void
  searchUrl: string
  submitUrl: string
  value: AirlineChoice | null
}

function Status({
  airline,
  copy,
}: {
  airline: AirlineChoice
  copy: AirlinePickerCopy
}) {
  return (
    <>
      {airline.pending && <Badge variant="secondary">{copy.pending}</Badge>}
      {airline.inactive && <Badge variant="outline">{copy.inactive}</Badge>}
    </>
  )
}
export default function AirlinePicker({
  triggerId,
  clear,
  invalid,
  onAdding,
  copy,
  countries,
  flightDate,
  onChange,
  searchUrl,
  submitUrl,
  value,
}: AirlinePickerProps) {
  const uid = useId()
  const id = triggerId ?? uid
  const [adding, setAdding] = useState(false)
  const [name, setName] = useState("")
  const [code, setCode] = useState("")
  const [countryId, setCountryId] = useState("")
  const [confirmed, setConfirmed] = useState(false)
  const [creating, setCreating] = useState(false)
  const [submissionErrorFields, setSubmissionErrorFields] = useState<string[]>(
    [],
  )

  function toggleAdding(next: boolean) {
    setAdding(next)
    onAdding?.(next)
  }
  function startSubmission(query: string) {
    setName(query.trim())
    setCode("")
    setCountryId("")
    setConfirmed(false)
    setSubmissionErrorFields([])
    toggleAdding(true)
  }

  async function handleSubmission() {
    setCreating(true)
    setSubmissionErrorFields([])

    try {
      const response = await fetch(submitUrl, {
        body: JSON.stringify({
          airline: {
            code: code.trim() || null,
            confirmed,
            country_id: countryId || null,
            name: name.trim(),
          },
        }),
        headers: jsonHeaders(),
        method: "POST",
      })
      const body = (await response.json()) as {
        airline?: AirlineChoice
        errors?: Record<string, string[]>
      }
      if (!response.ok || !body.airline) {
        setSubmissionErrorFields(Object.keys(body.errors ?? { base: [] }))
        return
      }

      onChange(body.airline)
      toggleAdding(false)
    } catch {
      setSubmissionErrorFields(["base"])
    } finally {
      setCreating(false)
    }
  }

  function submissionField(field: string, message: string) {
    const invalid = submissionErrorFields.includes(field)
    const errorId = `${uid}-${field}-error`
    return {
      invalid,
      control: {
        "aria-invalid": invalid,
        "aria-describedby": invalid ? errorId : undefined,
      },
      error: invalid ? <InlineError id={errorId} message={message} /> : null,
    }
  }

  if (!adding)
    return (
      <>
        <ReferenceInput
          id={id}
          invalid={invalid}
          value={value}
          onChange={onChange}
          catalog="airlines"
          date={flightDate}
          searchUrl={searchUrl}
          label={choiceLabel}
          copy={{
            clear,
            placeholder: copy.searchLabel,
            select: copy.select,
            loading: copy.searching,
            error: copy.searchError,
            empty: copy.noResults,
          }}
          option={(airline) => (
            <>
              <span className="min-w-0 flex-1">
                <span className="block font-medium">{airline.name}</span>
                <span className="block text-xs text-muted-foreground">
                  {choiceDetails(airline)}
                </span>
              </span>
              <Status airline={airline} copy={copy} />
            </>
          )}
          missing={(query) => (
            <Button
              className="mt-2"
              variant="outline"
              type="button"
              onClick={() => startSubmission(query)}
            >
              {copy.addAction}
            </Button>
          )}
        />
        {value && (value.pending || value.inactive) && (
          <div className="flex flex-wrap gap-1">
            <Status airline={value} copy={copy} />
          </div>
        )}
      </>
    )
  const nameField = submissionField("name", copy.validation.name)
  const codeField = submissionField("code", copy.validation.code)
  const countryField = submissionField("country_id", copy.validation.country)
  const confirmationField = submissionField(
    "confirmed",
    copy.validation.confirmation,
  )

  return (
    <fieldset disabled={creating} className="min-w-0 rounded-lg border p-3">
      <legend className="text-sm font-medium">{copy.addTitle}</legend>
      <FieldDescription className="mb-3">
        {copy.addDescription}
      </FieldDescription>
      <FieldGroup>
        <Field data-invalid={nameField.invalid}>
          <FieldLabel htmlFor={id}>{copy.fields.name.label}</FieldLabel>
          <Input
            {...nameField.control}
            id={id}
            maxLength={160}
            onChange={(event) => setName(event.target.value)}
            value={name}
          />
          {nameField.error}
        </Field>

        <Field data-invalid={codeField.invalid}>
          <FieldLabel htmlFor={id + "-code"}>
            {copy.fields.code.label}
          </FieldLabel>
          <Input
            {...codeField.control}
            id={id + "-code"}
            maxLength={3}
            onChange={(event) => setCode(event.target.value)}
            value={code}
          />
          <FieldDescription>{copy.fields.code.description}</FieldDescription>
          {codeField.error}
        </Field>

        <Field data-invalid={countryField.invalid}>
          <FieldLabel htmlFor={id + "-country"}>
            {copy.fields.country.label}
          </FieldLabel>
          <Select
            onValueChange={(nextValue) =>
              setCountryId(nextValue === "none" ? "" : nextValue)
            }
            value={countryId || "none"}
          >
            <SelectTrigger
              {...countryField.control}
              className="w-full"
              id={id + "-country"}
            >
              <SelectValue />
            </SelectTrigger>
            <SelectContent className="bg-background text-foreground">
              <SelectGroup>
                <SelectItem value="none">{copy.fields.country.none}</SelectItem>
                {countries.map((country) => (
                  <SelectItem key={country.id} value={country.id}>
                    {country.name}
                  </SelectItem>
                ))}
              </SelectGroup>
            </SelectContent>
          </Select>
          {countryField.error}
        </Field>

        <Field
          data-invalid={confirmationField.invalid}
          orientation="horizontal"
        >
          <Checkbox
            {...confirmationField.control}
            checked={confirmed}
            id={id + "-confirmation"}
            onCheckedChange={(checked) => setConfirmed(checked === true)}
          />
          <FieldContent>
            <FieldLabel htmlFor={id + "-confirmation"}>
              {copy.confirmation}
            </FieldLabel>
            {confirmationField.error}
          </FieldContent>
        </Field>

        {submissionErrorFields.includes("base") ? (
          <FormError message={copy.submitError} />
        ) : null}
      </FieldGroup>

      <div className="mt-4 flex flex-wrap gap-2">
        <Button
          type="button"
          variant="outline"
          onClick={() => toggleAdding(false)}
        >
          {copy.cancel}
        </Button>
        <Button
          disabled={creating || !confirmed}
          type="button"
          onClick={() => void handleSubmission()}
        >
          {creating ? <Spinner data-icon="inline-start" /> : null}
          {creating ? copy.creating : copy.createAction}
        </Button>
      </div>
    </fieldset>
  )
}
function choiceLabel(airline: AirlineChoice) {
  return airline.preferredCode
    ? `${airline.name} · ${airline.preferredCode}`
    : airline.name
}

function choiceDetails(airline: AirlineChoice) {
  return [airline.preferredCode, airline.countryName]
    .filter(Boolean)
    .join(" · ")
}

function jsonHeaders() {
  const csrfToken = document.querySelector<HTMLMetaElement>(
    'meta[name="csrf-token"]',
  )?.content
  return {
    Accept: "application/json",
    "Content-Type": "application/json",
    ...(csrfToken ? { "X-CSRF-Token": csrfToken } : {}),
  }
}
