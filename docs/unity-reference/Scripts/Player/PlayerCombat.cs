using System.Collections;
using System.Collections.Generic;
using UnityEngine;

public class PlayerCombat : MonoBehaviour
{
    public Animator animator;
    public GameObject gb;
    public Transform attackPoint;
    public float attackRange = 1f;
    public LayerMask enemyLayer;
    public float attackDamage = 10f;
    public float attackRate = 2f;
    float nextAttackTime = 0f;
    public float playerLevel;

    

    void Update()
    {
        playerLevel = gb.GetComponent<PlayerScript>().getLevel();

        attackDamage = attackDamage* playerLevel ;

        if (Time.time>= nextAttackTime){

            if (Input.GetMouseButtonDown(0)){
                    Attack();
                    nextAttackTime = Time.time + 1f/ attackRate;
                }
        }
    }

    void Attack(){
        
        animator.SetTrigger("Attack");
        Collider2D[] hitEnemies = Physics2D.OverlapCircleAll(attackPoint.position, attackRange, enemyLayer);
        foreach (Collider2D enemy in hitEnemies)
        {
            enemy.GetComponent<EnemyScript>().TakeDamage(attackDamage);
        }


    } 

    void OnDrawGizmos() {
        if(attackPoint == null){
            return;
        }

        Gizmos.DrawWireSphere(attackPoint.position, attackRange);
    }


}
