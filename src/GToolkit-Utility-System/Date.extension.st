Extension { #name : #Date }

{ #category : #'*GToolkit-Utility-System' }
Date >> asIso8601 [
	"Answer the receiver printed in ISO 8601 format (YYYY-MM-DD)"

	^ String
		streamContents: [ :stream | 
			BasicDatePrinter default
				printYMD: self
				withLeadingSpace: false
				on: stream ]
]

{ #category : #'*GToolkit-Utility-System' }
Date >> asIso8601Utc [
	^ self asIso8601
]
