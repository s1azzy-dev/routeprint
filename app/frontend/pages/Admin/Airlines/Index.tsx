import { router } from "@inertiajs/react"
import { useState } from "react"

import { Button } from "@/components/ui/button"
import { Input } from "@/components/ui/input"
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from "@/components/ui/table"
import AdminLayout, { type AdminNavigationSection } from "../AdminLayout"

type Copy = Record<
  | "title"
  | "heading"
  | "description"
  | "empty"
  | "user"
  | "original"
  | "candidate"
  | "actions"
  | "name"
  | "country"
  | "code"
  | "status"
  | "active"
  | "inactive"
  | "unknown"
  | "save"
  | "approve"
  | "reject"
  | "merge"
  | "match"
  | "confirm"
  | "previous"
  | "next",
  string
>
type Carrier = {
  name: string
  code: string | null
  country: string | null
  created: string
}
type Row = Carrier & {
  id: string
  url: string
  status: string
  submission: (Carrier & { userId: string | null }) | null
  matches: {
    id: string
    name: string
    country: string | null
    codes: string[]
  }[]
}
type Props = {
  copy: Copy
  rows: Row[]
  navigation: { sections: AdminNavigationSection[] }
  previous: string | null
  following: string | null
}

export default function Index({
  copy,
  rows,
  navigation,
  previous,
  following,
}: Props) {
  return (
    <AdminLayout
      title={copy.title}
      heading={copy.heading}
      description={copy.description}
      toolbarLabel={copy.title}
      navigation={navigation}
    >
      {rows.length ? (
        <Table>
          <TableHeader>
            <TableRow>
              {[copy.original, copy.candidate, copy.actions].map((title) => (
                <TableHead key={title}>{title}</TableHead>
              ))}
            </TableRow>
          </TableHeader>
          <TableBody>
            {rows.map((row) => (
              <Review key={row.id} row={row} copy={copy} />
            ))}
          </TableBody>
        </Table>
      ) : (
        <p role="status">{copy.empty}</p>
      )}
      <div className="flex gap-2">
        {previous && (
          <Button asChild variant="outline">
            <a href={previous}>{copy.previous}</a>
          </Button>
        )}
        {following && (
          <Button asChild variant="outline">
            <a href={following}>{copy.next}</a>
          </Button>
        )}
      </div>
    </AdminLayout>
  )
}

function Review({ row, copy }: { row: Row; copy: Copy }) {
  const [target, setTarget] = useState("")
  const [busy, setBusy] = useState(false)
  const original = row.submission
  function send(
    decision: "edit" | "approve" | "reject" | "merge",
    fields: Record<string, string> = {},
  ) {
    if (
      busy ||
      (decision !== "edit" &&
        !window.confirm(
          [
            copy[decision],
            row.name,
            decision === "merge"
              ? row.matches.find((match) => match.id === target)?.name
              : "",
            copy.confirm,
          ].join(" "),
        ))
    )
      return
    setBusy(true)
    router.patch(
      row.url,
      { decision, ...fields },
      { preserveScroll: true, onFinish: () => setBusy(false) },
    )
  }
  return (
    <TableRow>
      <TableCell className="max-w-60 align-top whitespace-normal break-words">
        <strong>{original?.name ?? row.name}</strong>
        <p>{[original?.code, original?.country].filter(Boolean).join(" · ")}</p>
        <time className="text-xs text-muted-foreground">
          {original?.created ?? row.created}
        </time>
        {original?.userId && (
          <p className="mt-2 text-xs text-muted-foreground">
            {copy.user} {original.userId}
          </p>
        )}
      </TableCell>
      <TableCell className="align-top">
        <form
          className="grid min-w-64 gap-2"
          onSubmit={(event) => {
            event.preventDefault()
            const data = new FormData(event.currentTarget)
            function field(key: string) {
              const value = data.get(key)
              return typeof value === "string" ? value : ""
            }
            send("edit", {
              name: field("name"),
              code: field("code"),
              country_code: field("country_code"),
              operational_status: field("operational_status"),
            })
          }}
        >
          <label>
            {copy.name}
            <Input
              name="name"
              required
              maxLength={160}
              defaultValue={row.name}
            />
          </label>
          <div className="grid grid-cols-2 gap-2">
            <label>
              {copy.code}
              <Input name="code" maxLength={3} defaultValue={row.code ?? ""} />
            </label>
            <label>
              {copy.country}
              <Input
                name="country_code"
                maxLength={2}
                defaultValue={row.country ?? ""}
              />
            </label>
          </div>
          <label>
            {copy.status}
            <select
              className="block h-9 w-full rounded-md border bg-background px-2"
              name="operational_status"
              defaultValue={row.status}
            >
              {(["active", "inactive", "unknown"] as const).map((value) => (
                <option key={value} value={value}>
                  {copy[value]}
                </option>
              ))}
            </select>
          </label>
          <Button disabled={busy} variant="outline">
            {copy.save}
          </Button>
        </form>
      </TableCell>
      <TableCell className="align-top">
        <div className="grid gap-2">
          <Button disabled={busy} onClick={() => send("approve")}>
            {copy.approve}
          </Button>
          <Button
            disabled={busy}
            variant="outline"
            onClick={() => send("reject")}
          >
            {copy.reject}
          </Button>
          {row.matches.length > 0 && (
            <>
              <label>
                {copy.match}
                <select
                  className="block h-9 w-full max-w-72 rounded-md border bg-background px-2"
                  value={target}
                  onChange={(event) => setTarget(event.target.value)}
                >
                  <option value="">—</option>
                  {row.matches.map((match) => (
                    <option key={match.id} value={match.id}>
                      {[match.name, ...match.codes, match.country, match.id]
                        .filter(Boolean)
                        .join(" · ")}
                    </option>
                  ))}
                </select>
              </label>
              <Button
                disabled={!target || busy}
                variant="secondary"
                onClick={() => send("merge", { target_id: target })}
              >
                {copy.merge}
              </Button>
            </>
          )}
        </div>
      </TableCell>
    </TableRow>
  )
}
