Extension { #name : #DateAndTime }

{ #category : #'*GToolkit-Utility-System' }
DateAndTime >> asIso8601 [
	"Answer the receiver in ISO 8601 format, in local time with its UTC offset"

	^ String
		streamContents: [ :stream | | dtOffset |
			self printIso8601DateAndTimeOn: stream.
			dtOffset := self offset.
			stream nextPut: (offset negative ifTrue: [ $- ] ifFalse: [ $+ ]).
			dtOffset abs hours
				printOn: stream
				base: 10
				length: 2
				padded: true.
			stream nextPut: $:.
			dtOffset abs minutes
				printOn: stream
				base: 10
				length: 2
				padded: true ]
]

{ #category : #'*GToolkit-Utility-System' }
DateAndTime >> asIso8601Utc [
	"Answer the receiver in ISO 8601 format, converted to UTC"

	^ String
		streamContents: [ :stream | 
			self asUTC printIso8601DateAndTimeOn: stream.
			stream nextPut: $Z ]
]

{ #category : #'*GToolkit-Utility-System' }
DateAndTime >> asLocalStringYMDHMS [
	^ self asLocal asStringYMDHMS
]

{ #category : #'*GToolkit-Utility-System' }
DateAndTime >> asStringYMDHMS [
	^ String streamContents: [ :aStream |
		self printYMDOn: aStream.
		aStream nextPut: Character space.
		self hour printOn: aStream base: 10 length: 2 padded: true.
		aStream nextPut: $:.
		self minute printOn: aStream base: 10 length: 2 padded: true.
		aStream nextPut: $:.
		self second printOn: aStream base: 10 length: 2 padded: true ]
]

{ #category : #'*GToolkit-Utility-System' }
DateAndTime class >> gtIsISO8601: aString [
	"Answer a boolean indicating whether the supplied string matches ISO8601 format"

	^ '(\d+)-(\d+)-(\d+)T(\d+)\:(\d+)\:(\d+)(\.(\d+))?([-+]\d+\:\d+|Z)?' asRegex 
		matches: aString

]

{ #category : #'*GToolkit-Utility-System' }
DateAndTime >> printIso8601DateAndTimeOn: aStream [
	| microSeconds |
	self printYMDOn: aStream.
	aStream nextPut: $T.
	self printHMSOn: aStream.
	microSeconds := self nanoSecond // 1000.
	microSeconds > 0
		ifTrue: [ aStream nextPut: $..
			microSeconds
				printOn: aStream
				base: 10
				length: 6
				padded: true ]
]
