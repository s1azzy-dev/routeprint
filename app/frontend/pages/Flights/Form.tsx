import { Head, Link } from "@inertiajs/react"
import { Button } from "@/components/ui/button"
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "@/components/ui/card"
import FlightForm from "./flight-form"
import type { FlightFormProps } from "./types"

export default function Form(props: FlightFormProps) {
  const { copy, urls } = props
  return (
    <main className="mx-auto w-full max-w-3xl px-4 py-8 sm:py-12">
      <Head title={copy.edit_title} />
      <Button asChild variant="ghost" className="mb-4">
        <Link href={urls.index}>{copy.back}</Link>
      </Button>
      <Card>
        <CardHeader>
          <CardTitle>
            <h1 className="text-2xl">{copy.edit_title}</h1>
          </CardTitle>
          <CardDescription>{copy.description}</CardDescription>
        </CardHeader>
        <CardContent>
          <FlightForm {...props} />
        </CardContent>
      </Card>
    </main>
  )
}
