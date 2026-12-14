import speech_recognition as sr
import threading
import queue
import time
import logging
import sys
import os
import datetime
import json

def recognize_speech_from_mic(
     timeout=5,
     phrase_time_limit=10,
     language="en-US",
     show_confidence=False,
     continuous=False,
     save_audio=False,
     audio_save_path="recorded_audio.wav",
     on_result=None,
     hotword=None,
     max_retries=3,
     log_file="recognition.log",
     save_transcript=False,
     transcript_path="transcript.txt",
     enable_noise_reduction=True,
     print_waveform=False,
     save_json_transcript=False,
     json_transcript_path="transcript.json",
     enable_partial_results=False,
     silence_threshold=400
):
     recognizer = sr.Recognizer()
     mic = sr.Microphone()
     audio_queue = queue.Queue()
     logging.basicConfig(filename=log_file, level=logging.INFO, format='%(asctime)s %(message)s')

     def save_transcript_to_file(text, confidence):
          if save_transcript:
               with open(transcript_path, "a", encoding="utf-8") as f:
                    timestamp = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
                    f.write(f"[{timestamp}] {text} (confidence: {confidence})\n")

     def save_transcript_to_json(text, confidence):
          if save_json_transcript:
               entry = {
                    "timestamp": datetime.datetime.now().isoformat(),
                    "text": text,
                    "confidence": confidence
               }
               if not os.path.exists(json_transcript_path):
                    with open(json_transcript_path, "w", encoding="utf-8") as f:
                         json.dump([entry], f, ensure_ascii=False, indent=2)
               else:
                    with open(json_transcript_path, "r+", encoding="utf-8") as f:
                         try:
                              data = json.load(f)
                         except Exception:
                              data = []
                         data.append(entry)
                         f.seek(0)
                         json.dump(data, f, ensure_ascii=False, indent=2)
                         f.truncate()

     def print_audio_waveform(audio):
          if not print_waveform:
               return
          import numpy as np
          import matplotlib.pyplot as plt
          data = audio.get_raw_data()
          arr = np.frombuffer(data, dtype=np.int16)
          plt.figure(figsize=(8, 2))
          plt.plot(arr)
          plt.title("Audio Waveform")
          plt.show()

     def listen_and_queue():
          with mic as source:
               if enable_noise_reduction:
                    recognizer.adjust_for_ambient_noise(source, duration=1)
               recognizer.energy_threshold = silence_threshold
               print("Ready! Please say something.")
               while True:
                    try:
                         audio = recognizer.listen(source, timeout=timeout, phrase_time_limit=phrase_time_limit)
                         if hotword:
                              try:
                                   hw_text = recognizer.recognize_google(audio, language=language)
                                   if hotword.lower() not in hw_text.lower():
                                        print(f"Hotword '{hotword}' not detected. Ignoring...")
                                        continue
                                   print(f"Hotword '{hotword}' detected. Listening for command...")
                                   audio = recognizer.listen(source, timeout=timeout, phrase_time_limit=phrase_time_limit)
                              except Exception:
                                   print("Could not detect hotword.")
                                   continue
                         audio_queue.put(audio)
                         if not continuous:
                              break
                    except sr.WaitTimeoutError:
                         print("Listening timed out while waiting for phrase to start.")
                         break

     def process_audio():
          while True:
               try:
                    audio = audio_queue.get(timeout=timeout + phrase_time_limit + 2)
               except queue.Empty:
                    break
               retries = 0
               while retries < max_retries:
                    try:
                         print("Recognizing...")
                         if print_waveform:
                              print_audio_waveform(audio)
                         response = recognizer.recognize_google(audio, language=language, show_all=True)
                         if save_audio:
                              base, ext = os.path.splitext(audio_save_path)
                              timestamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
                              path = f"{base}_{timestamp}{ext}"
                              with open(path, "wb") as f:
                                   f.write(audio.get_wav_data())
                         if not response or "alternative" not in response:
                              print("Sorry, I could not understand the audio.")
                              logging.info("Unrecognized audio.")
                              break
                         print("Recognition results:")
                         for alt in response["alternative"]:
                              transcript = alt.get("transcript", "")
                              confidence = alt.get("confidence", None)
                              if show_confidence and confidence is not None:
                                   print(f" - {transcript} (confidence: {confidence:.2f})")
                              else:
                                   print(f" - {transcript}")
                              logging.info(f"Transcript: {transcript}, Confidence: {confidence}")
                              save_transcript_to_file(transcript, confidence)
                              save_transcript_to_json(transcript, confidence)
                              if on_result:
                                   on_result(transcript, confidence)
                         break
                    except sr.UnknownValueError:
                         print("Sorry, I could not understand the audio.")
                         logging.info("UnknownValueError.")
                         break
                    except sr.RequestError as e:
                         print(f"Could not request results; {e}. Retrying...")
                         logging.error(f"RequestError: {e}")
                         retries += 1
                         time.sleep(1)
               if not continuous:
                    break

     listen_thread = threading.Thread(target=listen_and_queue)
     process_thread = threading.Thread(target=process_audio)
     listen_thread.start()
     process_thread.start()
     listen_thread.join()
     process_thread.join()

def cli_menu():
     print("Speech Recognition CLI")
     print("1. Start recognition")
     print("2. Change language")
     print("3. Toggle noise reduction")
     print("4. Toggle waveform display")
     print("5. Toggle transcript saving")
     print("6. Toggle JSON transcript saving")
     print("7. Set silence threshold")
     print("8. Exit")
     language = "en-US"
     enable_noise_reduction = True
     print_waveform = False
     save_transcript = False
     save_json_transcript = False
     silence_threshold = 400
     while True:
          choice = input("Select an option: ")
          if choice == "1":
               hotword = input("Enter hotword (or leave blank for none): ").strip() or None
               recognize_speech_from_mic(
                    timeout=5,
                    phrase_time_limit=10,
                    language=language,
                    show_confidence=True,
                    continuous=True,
                    save_audio=True,
                    audio_save_path="recorded_audio.wav",
                    on_result=lambda t, c: print(f"[Callback] Recognized: {t} (confidence: {c})"),
                    hotword=hotword,
                    save_transcript=save_transcript,
                    transcript_path="transcript.txt",
                    enable_noise_reduction=enable_noise_reduction,
                    print_waveform=print_waveform,
                    save_json_transcript=save_json_transcript,
                    json_transcript_path="transcript.json",
                    silence_threshold=silence_threshold
               )
          elif choice == "2":
               language = input("Enter language code (e.g., en-US, fr-FR): ").strip()
               print(f"Language set to {language}")
          elif choice == "3":
               enable_noise_reduction = not enable_noise_reduction
               print(f"Noise reduction {'enabled' if enable_noise_reduction else 'disabled'}.")
          elif choice == "4":
               print_waveform = not print_waveform
               print(f"Waveform display {'enabled' if print_waveform else 'disabled'}.")
          elif choice == "5":
               save_transcript = not save_transcript
               print(f"Transcript saving {'enabled' if save_transcript else 'disabled'}.")
          elif choice == "6":
               save_json_transcript = not save_json_transcript
               print(f"JSON transcript saving {'enabled' if save_json_transcript else 'disabled'}.")
          elif choice == "7":
               try:
                    silence_threshold = int(input("Enter new silence threshold (default 400): "))
                    print(f"Silence threshold set to {silence_threshold}")
               except ValueError:
                    print("Invalid value.")
          elif choice == "8":
               print("Exiting.")
               sys.exit(0)
          else:
               print("Invalid option.")

if __name__ == "__main__":
     cli_menu()