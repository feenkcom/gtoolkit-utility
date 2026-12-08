"
GToolkitUtilitySystemExtensionExamples proves examples to some of the extensions added by the package.
"
Class {
	#name : #GToolkitUtilitySystemExtensionExamples,
	#superclass : #Object,
	#traits : 'TAssertable',
	#classTraits : 'TAssertable classTrait',
	#category : #'GToolkit-Utility-System-Examples'
}

{ #category : #'examples - iso8601' }
GToolkitUtilitySystemExtensionExamples >> dateAndTimeAsIso8601MicroSeconds [
	<gtExample>
	<return: #String>
	| string |
	string := (DateAndTime
			year: 2026
			month: 12
			day: 8
			hour: 14
			minute: 30
			second: 5
			nanoSecond: 1234000
			offset: 1 hour) asIso8601.
	self assert: string equals: '2026-12-08T14:30:05.001234+01:00'.
	^ string
]

{ #category : #'examples - iso8601' }
GToolkitUtilitySystemExtensionExamples >> dateAndTimeAsIso8601NegativeOffset [
	<gtExample>
	<return: #String>
	| string |
	string := (DateAndTime
			year: 2026
			month: 12
			day: 8
			hour: 14
			minute: 30
			second: 5
			offset: (5 hours + 30 minutes) negated) asIso8601.
	self assert: string equals: '2026-12-08T14:30:05-05:30'.
	^ string
]

{ #category : #'examples - iso8601' }
GToolkitUtilitySystemExtensionExamples >> dateAndTimeAsIso8601SubMicroSecondIgnored [
	<gtExample>
	<return: #String>
	| string |
	string := (DateAndTime
			year: 2026
			month: 12
			day: 8
			hour: 14
			minute: 30
			second: 5
			nanoSecond: 999
			offset: 1 hour) asIso8601.
	self assert: string equals: '2026-12-08T14:30:05+01:00'.
	^ string
]

{ #category : #'examples - iso8601' }
GToolkitUtilitySystemExtensionExamples >> dateAndTimeAsIso8601Utc [
	<gtExample>
	<return: #String>
	| string |
	string := (DateAndTime
			year: 2026
			month: 12
			day: 8
			hour: 14
			minute: 30
			second: 5
			offset: 1 hour) asIso8601Utc.
	self assert: string equals: '2026-12-08T13:30:05Z'.
	^ string
]

{ #category : #'examples - iso8601' }
GToolkitUtilitySystemExtensionExamples >> dateAndTimeAsIso8601UtcMicroSeconds [
	<gtExample>
	<return: #String>
	| string |
	string := (DateAndTime
			year: 2026
			month: 12
			day: 8
			hour: 14
			minute: 30
			second: 5
			nanoSecond: 1234000
			offset: 1 hour) asIso8601Utc.
	self assert: string equals: '2026-12-08T13:30:05.001234Z'.
	^ string
]

{ #category : #'examples - iso8601' }
GToolkitUtilitySystemExtensionExamples >> dateAndTimeAsIso8601WholeSeconds [
	<gtExample>
	<return: #String>
	| string |
	string := (DateAndTime
			year: 2026
			month: 12
			day: 8
			hour: 14
			minute: 30
			second: 5
			offset: 1 hour) asIso8601.
	self assert: string equals: '2026-12-08T14:30:05+01:00'.
	^ string
]

{ #category : #'examples - iso8601' }
GToolkitUtilitySystemExtensionExamples >> dateAsIso8601 [
	<gtExample>
	<return: #String>
	| string |
	string := (Date
			year: 2026
			month: 12
			day: 8) asIso8601.
	self assert: string equals: '2026-12-08'.
	^ string
]

{ #category : #'examples - iso8601' }
GToolkitUtilitySystemExtensionExamples >> dateAsIso8601Utc [
	<gtExample>
	<return: #String>
	| date |
	date := Date
			year: 2026
			month: 12
			day: 8.
	self assert: date asIso8601Utc equals: date asIso8601.
	^ date asIso8601Utc
]

{ #category : #examples }
GToolkitUtilitySystemExtensionExamples >> gtQuiescentProcesses [
	"Confirm that ProcessorScheduler>>gtQuiescentProcesses includes the expected processes"

	<gtExample>
	<return: #GToolkitUtilitySystemExtensionExamples>
	| currentPriority proc1 proc2 quiescentProcesses |
	"Attempting to step through this in the debugger is bound to end in tears..."
	currentPriority := Processor activeProcess priority.
	proc1 := [ 100 factorial ] forkAt: currentPriority - 1.
	proc2 := [ 100 factorial ] forkAt: currentPriority - 1.
	quiescentProcesses := Processor gtQuiescentProcesses.
	self deny: proc1 isTerminated.
	self deny: proc2 isTerminated.
	self assert: (quiescentProcesses includes: proc1).
	self assert: (quiescentProcesses includes: proc2)
]

{ #category : #examples }
GToolkitUtilitySystemExtensionExamples >> osCopyTo [
	"Demonstrate copying a file using the OS utilities"

	<gtExample>
	<return: #GToolkitUtilitySystemExtensionExamples>
	| srcFile dstFile |
	srcFile := FileReference
			newTempFilePrefix: 'GToolkit-Utiltiy-System'
			suffix: '-test.txt'.
	self
		deny: srcFile exists
		description: [ srcFile fullName , ' exists before creation' ].
	dstFile := FileReference
			newTempFilePrefix: 'GToolkit-Utiltiy-System'
			suffix: '-test.txt'.
	[ srcFile writeStreamDo: [ :stream | stream print: DateAndTime now ].
	self
		deny: dstFile exists
		description: [ dstFile fullName , ' exists before creation' ].
	srcFile osCopyTo: dstFile.
	self assert: dstFile exists description: [ 'osCopyTo: dstFile doesn''t exist' ].
	self assert: srcFile size equals: dstFile size ]
		ensure: [ srcFile ensureDelete.
			dstFile ensureDelete ]
]
