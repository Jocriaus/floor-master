using System.Collections;
using System.Collections.Generic;
using UnityEngine;

public class PlayerMovement : MonoBehaviour
{
    
    public float moveSpeed = 6f; 
    public GameObject attackPoint;
    public Rigidbody2D rb;
    public Animator animator;
    Vector2 movement; 

    void Update()
    {
        movement.x = Input.GetAxisRaw("Horizontal");
        movement.y = Input.GetAxisRaw("Vertical");
        animator.SetFloat("Horizontal", movement.x);
        animator.SetFloat("Vertical", movement.y);
        animator.SetFloat("Speed", movement.sqrMagnitude);
        
        if(movement.x == 1){
            attackPoint.transform.localPosition = new Vector3(0.5f, -0.56f, 0);
        }else if(movement.x == -1){
            attackPoint.transform.localPosition = new Vector3(-0.4f, -0.56f, 0);
        }else if(movement.y == 1){
            attackPoint.transform.localPosition = new Vector3(0,  0.4f, 0);
        }else if(movement.y == -1){
            attackPoint.transform.localPosition = new Vector3(0,-0.83f, 0);
        }else if(movement.sqrMagnitude < 0.01){
            attackPoint.transform.localPosition = new Vector3(0, -0.83f, 0);
        }

    } 

    void FixedUpdate() 
    {
        rb.MovePosition(rb.position + movement * moveSpeed * Time.fixedDeltaTime);
        


    }
}
