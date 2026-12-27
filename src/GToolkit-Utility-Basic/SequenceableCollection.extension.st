Extension { #name : #SequenceableCollection }

{ #category : #'*GToolkit-Utility-Basic' }
SequenceableCollection >> reverseDetectIndex: aBlock ifNone: exceptionBlock [
	"Return the index of last element that satisfies aBlock.
	If no matching element is found, evaluate exceptionBlock."

	"(#(1 5 10) reverseDetectIndex: [ :each | each > 3 ] ifNone: ['Not found']) >>> 3"
	"(#(1 5 10) reverseDetectIndex: [ :each | each > 15 ] ifNone: ['Not found']) >>> 'Not found'"

	self reverseWithIndexDo: [:each :index | (aBlock value: each) ifTrue: [^ index]].
	^ exceptionBlock value
]
