"
I hold the self-contained Smalltalk sources that run unchanged in a plain Pharo base image and in the GT image: the snapshot script (run 1, hashes) and the sources script (run 2, sources of given keys).
"
Class {
	#name : #GtPharoUpgradeScripts,
	#superclass : #Object,
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #markers }
GtPharoUpgradeScripts class >> checkOutput: anOutputFile of: aDescription [
	(self errorFileOf: anOutputFile) exists
		ifTrue: [ ^ self
				error: aDescription , ' failed: ' , (self errorFileOf: anOutputFile) contents ].
	(self isComplete: anOutputFile)
		ifFalse: [ ^ self
				error: aDescription , ' did not finish: no ' , (self doneFileOf: anOutputFile) basename ].
	^ anOutputFile asFileReference
]

{ #category : #scripts }
GtPharoUpgradeScripts class >> compileCheckScriptSource [
	"Run 3. The block source runs unchanged in a plain Pharo base image: it must not reference self, GT classes or outer variables. It declares the slots and class variables GT adds, then parses (isParseError), analyses and compiles each GT source without installing it. Sends to self and super are checked against the receiver class; other sends against every selector of the image. The output file is complete only when the .done file exists"

	^ [ :inPath :outPath | 
	| outRef doneRef errorRef request selectors results declare |
	outRef := outPath asFileReference.
	doneRef := outRef parent / (outRef basename , '.done').
	errorRef := outRef parent / (outRef basename , '.error').
	{outRef.
		doneRef.
		errorRef} do: [ :each | each ensureDelete ].
	[ request := STON fromString: inPath asFileReference contents.
	results := OrderedCollection new.
	declare := [ :aClassName :aBlock | 
		[ aBlock value ]
			on: Error , Warning
			do: [ :e | 
				results
					add: {aClassName.
							'0'.
							''.
							'declarationError: ' , e messageText asString.
							#().
							#().
							#().
							#()} ] ].
	(request at: 'declarations')
		do: [ :each | 
			(Smalltalk globals at: (each at: 1) asSymbol ifAbsent: [ nil ])
				ifNotNil: [ :cls | 
					(each at: 2)
						do: [ :n | 
							declare
								value: (each at: 1)
								value: [ (cls instVarNames includes: n) ifFalse: [ cls addInstVarNamed: n ] ] ].
					(each at: 3)
						do: [ :n | 
							declare
								value: (each at: 1)
								value: [ (cls classSide instVarNames includes: n)
										ifFalse: [ cls classSide addInstVarNamed: n ] ] ].
					(each at: 4)
						do: [ :n | 
							declare
								value: (each at: 1)
								value: [ (cls classVarNames includes: n asSymbol) ifFalse: [ cls addClassVarNamed: n ] ] ] ] ].
	selectors := IdentitySet new.
	Smalltalk globals allBehaviorsDo: [ :b | selectors addAll: b selectors ].
	(request at: 'methods')
		do: [ :each | 
			| cls status undeclared unknown selfUnknown superUnknown |
			undeclared := Set new.
			unknown := Set new.
			selfUnknown := Set new.
			superUnknown := Set new.
			cls := Smalltalk globals at: (each at: 1) asSymbol ifAbsent: [ nil ].
			(cls notNil and: [ (each at: 2) = '1' ]) ifTrue: [ cls := cls classSide ].
			status := cls
					ifNil: [ 'noClass' ]
					ifNotNil: [ [ | ast |
						ast := cls compiler
								source: (each at: 4);
								parse.
						(ast allChildren anySatisfy: [ :node | node isParseError ])
							ifTrue: [ 'syntaxError' ]
							ifFalse: [ ast doSemanticAnalysisIn: cls.
								ast allChildren
									do: [ :node | 
										(node isVariable
											and: [ [ node variable isUndeclaredVariable ] on: Error do: [ false ] ])
											ifTrue: [ undeclared add: node name ].
										node isMessage
											ifTrue: [ node isSuperSend
													ifTrue: [ (cls superclass notNil and: [ cls superclass canUnderstand: node selector ])
															ifFalse: [ superUnknown add: node selector ] ]
													ifFalse: [ node isSelfSend
															ifTrue: [ (cls canUnderstand: node selector) ifFalse: [ selfUnknown add: node selector ] ]
															ifFalse: [ (selectors includes: node selector) ifFalse: [ unknown add: node selector ] ] ] ] ].
								[ cls compiler
									source: (each at: 4);
									compile.
								'ok' ]
									on: Error , Warning
									do: [ :e | 'compileError: ' , e messageText asString ] ] ]
							on: Error , Warning
							do: [ :e | 'error: ' , e messageText asString ] ].
			results
				add: {each at: 1.
						each at: 2.
						each at: 3.
						status.
						undeclared asArray.
						unknown asArray.
						selfUnknown asArray.
						superUnknown asArray} ].
	outRef
		writeStreamDo: [ :out | out nextPutAll: (STON toString: results asArray) ].
	doneRef writeStreamDo: [ :s | s nextPutAll: 'done' ] ]
		on: Error
		do: [ :e | 
			errorRef
				writeStreamDo: [ :s | s nextPutAll: e class name , ': ' , e messageText asString ] ].
	outRef fullName ] sourceNode sourceCode
]

{ #category : #markers }
GtPharoUpgradeScripts class >> deleteOutput: anOutputFile [
	{anOutputFile asFileReference.
		self doneFileOf: anOutputFile.
		self errorFileOf: anOutputFile} do: [ :each | each ensureDelete ]
]

{ #category : #markers }
GtPharoUpgradeScripts class >> doneFileOf: anOutputFile [
	^ anOutputFile asFileReference parent
		/ (anOutputFile asFileReference basename , '.done')
]

{ #category : #markers }
GtPharoUpgradeScripts class >> errorFileOf: anOutputFile [
	^ anOutputFile asFileReference parent
		/ (anOutputFile asFileReference basename , '.error')
]

{ #category : #running }
GtPharoUpgradeScripts class >> evaluateInThisImage: aScriptSource with: anArray [
	^ (Smalltalk compiler evaluate: aScriptSource) valueWithArguments: anArray
]

{ #category : #running }
GtPharoUpgradeScripts class >> headlessExpressionForScriptFile: aScriptFile arguments: anArray [
	^ String
		streamContents: [ :s | 
			s
				nextPutAll: '(Smalltalk compiler evaluate: ';
				print: aScriptFile fullName;
				nextPutAll: ' asFileReference contents) valueWithArguments: { '.
			anArray
				do: [ :each | each ifNil: [ s nextPutAll: 'nil' ] ifNotNil: [ s print: each asString ] ]
				separatedBy: [ s nextPutAll: '. ' ].
			s nextPutAll: ' }' ]
]

{ #category : #markers }
GtPharoUpgradeScripts class >> isComplete: anOutputFile [
	^ anOutputFile asFileReference exists
		and: [ (self doneFileOf: anOutputFile) exists ]
]

{ #category : #scripts }
GtPharoUpgradeScripts class >> snapshotFormatVersion [
	"4: alias globals (A lines)"

	^ 4
]

{ #category : #scripts }
GtPharoUpgradeScripts class >> snapshotScriptSource [
	"The block source runs unchanged in a plain Pharo base image and in the GT image: it must not reference self, GT classes or outer variables. Tabs and line breaks inside a field (e.g. a protocol name) are replaced by spaces. The output file is complete only when the .done file exists"

	^ [ :outPath :classNamesOrNil | 
	| tab sourceKey joined classes outRef doneRef errorRef packages clean |
	tab := String with: Character tab.
	outRef := outPath asFileReference.
	doneRef := outRef parent / (outRef basename , '.done').
	errorRef := outRef parent / (outRef basename , '.error').
	{outRef.
		doneRef.
		errorRef} do: [ :each | each ensureDelete ].
	sourceKey := [ :aString | 
		| s bytes |
		s := aString asString.
		bytes := s isByteString ifTrue: [ s ] ifFalse: [ s utf8Encoded ].
		s size printString , '-'
			, (ByteString stringHash: s initialHash: 0) printString , '-'
			, (ZipWriteStream
					updateCrc: 16rFFFFFFFF
					from: 1
					to: bytes size
					in: bytes) printString ].
	clean := [ :aField | 
		(aField ifNil: [ '' ]) asString
			collect: [ :c | 
				(c = Character tab or: [ c = Character cr or: [ c = Character lf ] ])
					ifTrue: [ $  ]
					ifFalse: [ c ] ] ].
	joined := [ :aCollection | 
		String
			streamContents: [ :st | aCollection do: [ :e | st nextPutAll: e asString ] separatedBy: [ st space ] ] ].
	[ classes := classNamesOrNil
			ifNil: [ Smalltalk globals allClassesAndTraits ]
			ifNotNil: [ classNamesOrNil collect: [ :n | Smalltalk globals at: n asSymbol ] ].
	packages := classNamesOrNil
			ifNil: [ Smalltalk packageOrganizer packages collect: [ :p | p name ] ]
			ifNotNil: [ (classes collect: [ :c | c package name ]) asSet asArray ].
	outRef
		writeStreamDo: [ :out | 
			| line |
			line := [ :fields | 
				fields
					do: [ :f | out nextPutAll: (clean value: f) ]
					separatedBy: [ out nextPutAll: tab ].
				out nextPut: Character lf ].
			line
				value: {'V'.
						SystemVersion current printString}.
			packages
				do: [ :p | 
					line
						value: {'P'.
								p} ].
			classNamesOrNil
				ifNil: [ Smalltalk globals
						keysAndValuesDo: [ :aName :aValue | 
							[ (aValue isBehavior and: [ aValue name ~= aName ])
								ifTrue: [ line
										value: {'A'.
												aName.
												aValue name} ] ]
								on: Error
								do: [ :e | 
									line
										value: {'E'.
												aName.
												e class name.
												e messageText asString} ] ] ].
			classes
				do: [ :cls | 
					[ line
						value: {'C'.
								cls name.
								cls isTrait ifTrue: [ '1' ] ifFalse: [ '0' ].
								cls isTrait
									ifTrue: [ '' ]
									ifFalse: [ cls superclass ifNil: [ 'nil' ] ifNotNil: [ :sup | sup name ] ].
								joined value: (cls slots collect: [ :sl | sl definitionString ]).
								joined
									value: (cls classSide slots collect: [ :sl | sl definitionString ]).
								joined
									value: (cls isTrait
											ifTrue: [ #() ]
											ifFalse: [ cls classVarNames asSortedCollection asArray ]).
								joined
									value: (cls isTrait
											ifTrue: [ #() ]
											ifFalse: [ cls sharedPoolNames asSortedCollection asArray ]).
								cls traitCompositionString , ' / '
									, cls classSide traitCompositionString.
								cls package name.
								cls packageTag name}.
					{cls.
						cls classSide}
						withIndexDo: [ :side :i | 
							side localMethods
								do: [ :m | 
									line
										value: {'M'.
												cls name.
												i = 2 ifTrue: [ '1' ] ifFalse: [ '0' ].
												m selector.
												m package ifNil: [ '' ] ifNotNil: [ :p | p name ].
												m protocolName ifNil: [ '' ].
												m isExtension ifTrue: [ '1' ] ifFalse: [ '0' ].
												sourceKey value: m sourceCode.
												(m pragmaAt: #gtPharoPatch:)
													ifNil: [ '' ]
													ifNotNil: [ :pr | pr arguments first ]} ] ] ]
						on: Error
						do: [ :e | 
							line
								value: {'E'.
										cls name.
										e class name.
										e messageText asString} ] ] ].
	doneRef writeStreamDo: [ :s | s nextPutAll: 'done' ] ]
		on: Error
		do: [ :e | 
			errorRef
				writeStreamDo: [ :s | s nextPutAll: e class name , ': ' , e messageText asString ] ].
	outRef fullName ] sourceNode sourceCode
]

{ #category : #scripts }
GtPharoUpgradeScripts class >> sourcesScriptSource [
	"The block source runs unchanged in a plain Pharo base image and in the GT image: it must not reference self, GT classes or outer variables. The output file is complete only when the .done file exists"

	^ [ :keysPath :outPath | 
	| tab results outRef doneRef errorRef |
	tab := String with: Character tab.
	outRef := outPath asFileReference.
	doneRef := outRef parent / (outRef basename , '.done').
	errorRef := outRef parent / (outRef basename , '.error').
	{outRef.
		doneRef.
		errorRef} do: [ :each | each ensureDelete ].
	[ results := OrderedCollection new.
	keysPath asFileReference contents lines
		do: [ :aLine | 
			| fields cls side m |
			fields := aLine substrings: tab.
			cls := Smalltalk globals at: fields first asSymbol ifAbsent: [ nil ].
			side := cls
					ifNotNil: [ fields second = '1' ifTrue: [ cls classSide ] ifFalse: [ cls ] ].
			m := side
					ifNotNil: [ side compiledMethodAt: fields third asSymbol ifAbsent: [ nil ] ].
			results
				add: {fields first.
						fields second.
						fields third.
						m ifNotNil: [ m sourceCode asString ]} ].
	outRef
		writeStreamDo: [ :out | out nextPutAll: (STON toString: results asArray) ].
	doneRef writeStreamDo: [ :s | s nextPutAll: 'done' ] ]
		on: Error
		do: [ :e | 
			errorRef
				writeStreamDo: [ :s | s nextPutAll: e class name , ': ' , e messageText asString ] ].
	outRef fullName ] sourceNode sourceCode
]

{ #category : #running }
GtPharoUpgradeScripts class >> uniqueRunName: aPrefix [
	^ aPrefix , '-' , (UUID new asString first: 8)
]
