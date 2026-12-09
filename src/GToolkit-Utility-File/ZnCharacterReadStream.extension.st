Extension { #name : #ZnCharacterReadStream }

{ #category : #'*GToolkit-Utility-File' }
ZnCharacterReadStream >> gtIndexOfLineNumbers: aSortedArray [
	"Answer character offsets relative to the current stream position for line numbers in ascending order."

	| currentLine offset |
	currentLine := 1.
	offset := 0.
	^ Array
		streamContents: [ :resultStream | 
			aSortedArray
				do: [ :lineNumber | 
					[ currentLine < lineNumber and: [ self atEnd not ] ]
						whileTrue: [ | character |
							character := self next.
							offset := offset + 1.
							character = Character lf ifTrue: [ currentLine := currentLine + 1 ].
							character = Character cr
								ifTrue: [ (self peekFor: Character lf) ifTrue: [ offset := offset + 1 ].
									currentLine := currentLine + 1 ] ].
					resultStream nextPut: offset ] ]
]

{ #category : #'*GToolkit-Utility-File' }
ZnCharacterReadStream >> indexOfSubCollection: aString [
	| buffer startIndex |

	buffer := self next: aString size.
	startIndex := 1.
	[ self atEnd ] whileFalse:
		[ buffer = aString ifTrue: [ ^ startIndex ].
		startIndex := startIndex + 1.
		buffer := buffer allButFirst, self next asString. ].
	^ 0
]
