# 計算モデル
## この章でやること
This chapter introduces Turing machines, counter machines, and the lambda calculus and explores which functions on natural numbers they can compute.

## はじめに
計算とは何かを定式化しているのが計算モデル。
プログラミング言語も計算モデルと考えることができる。
プログラミング言語以外の計算モデルもいろいろある。

それぞれの計算モデルでどれぐらいの計算ができるかを考えてみると、
その強さは、大体全部 Turing machine と同じぐらいの強さになることが知られている。
（ ref: Church-Turing thesis ）
この強さをもつ計算モデルを Turing complete という。

例えば計算モデルで自然数から自然数への関数のうち、
どれぐらいが（その計算モデルを使って）計算できるかを考えてみると、
Turing complete な計算モデルが計算できるのは再帰関数と呼ばれるクラスになる。

そういう話は詳しくやらずに
ここは Turing complete な計算モデルをいろいろ載せておくことを目的にしている。
